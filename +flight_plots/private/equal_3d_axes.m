function equal_3d_axes(ax)
%EQUAL_3D_AXES Give the three spatial axes the same units and span.
limits = reshape(axis(ax), 2, 3);
centers = mean(limits, 1);
halfSpan = max(diff(limits, 1, 1))/2;
limits = [centers - halfSpan; centers + halfSpan];
axis(ax, limits(:).');
daspect(ax, [1, 1, 1]);
pbaspect(ax, [1, 1, 1]);
ax.ZDir = 'normal';
end
