#!/usr/bin/env python3
"""Sample instantaneous OpenFOAM velocity onto a FlightSim grid."""

import argparse
import json
from pathlib import Path
from tempfile import TemporaryDirectory

import numpy as np
import vtk
from vtk.util.numpy_support import vtk_to_numpy


CASE_ROOT = Path("/home/nakamura/OpenFOAM/nakamura-13/run")
GRIDS = {
    "BuildingFlow": ((-101, -151, 0), (201, 151, 130), ((-25, 25, -25, 25, 0, 100),)),
    "QuadBuildingsFlow": (
        (-151, -151, 0),
        (251, 151, 130),
        tuple((xmin, xmin + 50, ymin, ymin + 50, 0, 100)
              for xmin in (-75, 25) for ymin in (-75, 25)),
    ),
}


def snapshot_times(case, start, end):
    times = {}
    for directory in case.iterdir():
        try:
            time = float(directory.name)
        except ValueError:
            continue
        has_velocity = (directory / "U").is_file() or (directory / "U.gz").is_file()
        if has_velocity and np.isfinite(time) and start <= time <= end:
            if time in times:
                raise ValueError(f"Multiple OpenFOAM directories for t={time:g}")
            if (directory / "polyMesh").exists():
                raise ValueError(f"Expected a static mesh, found {directory / 'polyMesh'}")
            times[time] = directory
    if len(times) < 2:
        raise ValueError(f"Need at least two U snapshots in {case} between {start:g} and {end:g} s")
    return dict(sorted(times.items()))


def interpolation_stencil(mesh, x, y, z, fluid_points):
    """Find each sample's cell and point weights once on the static mesh."""
    locator = vtk.vtkStaticCellLocator()
    locator.SetDataSet(mesh)
    locator.BuildLocator()
    cell = vtk.vtkGenericCell()
    max_nodes = mesh.GetMaxCellSize()
    point_ids = np.zeros((len(fluid_points), max_nodes), dtype=np.int32)
    weights = np.zeros(point_ids.shape, dtype=np.float32)
    cell_weights = [0.0] * max_nodes
    parametric = [0.0] * 3

    for sample, point in enumerate(fluid_points):
        yz, ix = divmod(int(point), len(x))
        iz, iy = divmod(yz, len(y))
        position = (x[ix], y[iy], z[iz])
        if locator.FindCell(position, 0.0, cell, parametric, cell_weights) < 0:
            raise ValueError(f"Fluid sample {position} lies outside the OpenFOAM mesh")
        nodes = cell.GetNumberOfPoints()
        point_ids[sample, :nodes] = [cell.GetPointId(i) for i in range(nodes)]
        weights[sample, :nodes] = cell_weights[:nodes]
    return point_ids, weights


def export(case, output, times, spacing, geometry):
    origin, upper, buildings = geometry
    dimensions = (np.rint((np.array(upper) - origin) / spacing) + 1).astype(int)
    x, y, z = (axis_origin + spacing * np.arange(size)
               for axis_origin, size in zip(origin, dimensions))
    if not np.allclose([x[-1], y[-1], z[-1]], upper):
        raise ValueError("Spacing must divide each grid extent")

    # VTK orders grid points with x varying fastest, followed by y and z.
    walls = np.zeros((len(z), len(y), len(x)), dtype=bool)
    walls[z == 0, :, :] = True
    for bounds in buildings:
        for axis, (low, high) in zip((x, y, z), zip(bounds[::2], bounds[1::2])):
            if any(not np.any(np.isclose(axis, wall, rtol=0, atol=1e-8)) for wall in (low, high)):
                raise ValueError("Spacing must put all building faces on grid planes")
        xmin, xmax, ymin, ymax, zmin, zmax = bounds
        walls |= ((x >= xmin) & (x <= xmax))[None, None, :] & (
            (y >= ymin) & (y <= ymax))[None, :, None] & (
            (z >= zmin) & (z <= zmax))[:, None, None]
    fluid_points = np.flatnonzero(~walls.ravel())
    # Ground and building points stay at zero to enforce the no-slip walls.
    values = np.zeros((walls.size, 3), dtype="<f4")

    if output.exists():
        raise FileExistsError(f"Output already exists: {output}. Choose a new output directory.")
    output.parent.mkdir(parents=True, exist_ok=True)
    with TemporaryDirectory(prefix="flightsim-foam-") as case_dir, TemporaryDirectory(
        prefix=".les-", dir=output.parent
    ) as staging:
        case_dir = Path(case_dir)
        # Keep the original OpenFOAM case read-only, including the reader marker.
        for directory in (case / "constant", case / "system", *times.values()):
            (case_dir / directory.name).symlink_to(directory, target_is_directory=True)
        marker = case_dir / f"{case.name}.foam"
        marker.touch()
        staging = Path(staging)

        reader = vtk.vtkOpenFOAMReader()
        reader.SetFileName(str(marker))
        reader.CacheMeshOn()
        reader.CreateCellToPointOn()
        reader.SkipZeroTimeOff()
        reader.ListTimeStepsByControlDictOff()
        reader.UpdateInformation()
        if not np.array_equal(vtk_to_numpy(reader.GetTimeValues()), list(times)):
            raise ValueError("OpenFOAM reader times do not match the selected U directories")
        reader.DisableAllCellArrays()
        reader.DisableAllPatchArrays()
        reader.SetCellArrayStatus("U", 1)
        reader.SetPatchArrayStatus("internalMesh", 1)

        for index, time in enumerate(times, 1):
            reader.UpdateTimeStep(time)
            mesh = reader.GetOutput().GetBlock(0)
            if mesh is None or mesh.GetPointData().GetArray("U") is None:
                raise ValueError(f"Cannot read cell velocity U at t={time:g} s")
            if index == 1:
                print("Computing spatial interpolation weights", flush=True)
                point_ids, weights = interpolation_stencil(mesh, x, y, z, fluid_points)
            velocity = vtk_to_numpy(mesh.GetPointData().GetArray("U"))
            # Gather the contributing point velocities in bounded batches.
            for start in range(0, len(fluid_points), 65536):
                batch = slice(start, start + 65536)
                block = np.einsum("ij,ijk->ik", weights[batch], velocity[point_ids[batch]])
                if not np.all(np.isfinite(block)):
                    raise ValueError(f"Nonfinite fluid samples at t={time:g} s")
                values[fluid_points[batch]] = block
            values.tofile(staging / f"U_{index:04d}.bin")
            print(f"{index}/{len(times)}  t={time:g} s", flush=True)

        metadata = {
            "times": list(times),
            "origin": origin,
            "spacing": spacing,
            "dimensions": dimensions.tolist(),
            "building_bounds": buildings[0] if len(buildings) == 1 else buildings,
        }
        (staging / "grid.json").write_text(json.dumps(metadata, indent=2) + "\n")
        staging.rename(output)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--dataset", choices=GRIDS, default="BuildingFlow",
                        help="building layout to sample (default: BuildingFlow)")
    parser.add_argument("--case", type=Path, help="override the OpenFOAM case directory")
    parser.add_argument("--output", type=Path, help="override the LES output directory")
    parser.add_argument("--start", type=float, default=1, help="first LES time to include (s)")
    parser.add_argument("--end", type=float, default=float("inf"), help="last LES time to include (s)")
    parser.add_argument("--spacing", type=float, default=2, choices=(1, 2), help="grid spacing (m)")
    args = parser.parse_args()
    case = (args.case or CASE_ROOT / args.dataset).resolve()
    output = args.output or Path(__file__).resolve().parent / f"{args.dataset.lower()}_les"
    times = snapshot_times(case, args.start, args.end)
    export(case, output.resolve(), times, args.spacing, GRIDS[args.dataset])


if __name__ == "__main__":
    main()
