extends RefCounted
## Test the rendered extent, including any light that can reach the
## screen from outside. Frustum planes point out of the camera volume.

static func active(viewport: Viewport) -> bool:
	return not (viewport is SubViewport and viewport.render_target_update_mode==SubViewport.UPDATE_DISABLED)

static func sees(camera: Camera3D, bounds: AABB) -> bool:
	return camera!=null and intersects(camera.get_frustum(),bounds)

static func intersects(planes: Array[Plane], bounds: AABB) -> bool:
	var centre := bounds.get_center()
	var half := bounds.size*.5
	for plane in planes:
		if plane.distance_to(centre)>plane.normal.abs().dot(half):
			return false
	return not planes.is_empty()

static func sphere(planes: Array[Plane], centre: Vector3, radius: float) -> bool:
	for plane in planes:
		if plane.distance_to(centre)>radius:
			return false
	return not planes.is_empty()
