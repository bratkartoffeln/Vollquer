extends RefCounted
## Shared by the visible scene and the headless runner.

static func error(tree: SceneTree) -> String:
	var version: Dictionary = Engine.get_version_info()
	if version.major != 4 or version.minor != 8 or version.status != "stable":
		return "Godot 4.8-stable erforderlich; vorhanden: " + str(version.string)
	if Engine.physics_ticks_per_second != 120:
		return "Physiktakt muss 120 Hz betragen."
	if ProjectSettings.get_setting("physics/3d/physics_engine") != "Jolt Physics" \
			or tree.root.world_3d.direct_space_state.get_class() != "JoltPhysicsDirectSpaceState3D":
		return "Jolt ist nicht konfiguriert oder nicht aktiv."
	return ""
