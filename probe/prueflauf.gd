extends SceneTree

const HZ := 120
const TICKS := 2 * HZ
const LOCAL := "127.0.0.1"
const MESSAGE := "probe-01"
const WHEELS := [Vector3(-0.7, 0, -1.3), Vector3(0.7, 0, -1.3),
                 Vector3(-0.7, 0, 1.3), Vector3(0.7, 0, 1.3)]

var ground := StaticBody3D.new()
var bodies: Array[RigidBody3D] = []
var server := ENetMultiplayerPeer.new()
var client := ENetMultiplayerPeer.new()
var sent := false
var received := false
var tick := 0
var hits := 0
var failed := false

func _initialize() -> void:
    var version := Engine.get_version_info()
    var backend := root.world_3d.direct_space_state.get_class()
    print("Godot ", version.string, " / ", backend, " / ", Engine.physics_ticks_per_second, " Hz")
    if version.major != 4 or version.minor != 8:
        return fail("Godot 4.8.x erforderlich.")
    if ProjectSettings.get_setting("physics/common/physics_ticks_per_second") != HZ \
            or Engine.physics_ticks_per_second != HZ:
        return fail("Physiktakt muss 120 Hz betragen.")
    if ProjectSettings.get_setting("physics/3d/physics_engine") != "Jolt Physics" \
            or backend != "JoltPhysicsDirectSpaceState3D":
        return fail("Jolt ist nicht konfiguriert oder nicht aktiv.")

    add_box(ground, Vector3(24, 1, 24), Vector3(0, -0.5, 0))
    for i in range(8):
        var body := RigidBody3D.new()
        body.mass = 1000.0
        var start := Vector3((i % 4) * 4 - 6, 1.4 + i * 0.1, -3 if i < 4 else 3)
        add_box(body, Vector3(1.8, 0.8, 4), start)
        bodies.append(body)

    server.set_bind_ip(LOCAL)
    client.set_bind_ip(LOCAL)
    var err := server.create_server(0, 1) # Freien UDP-Port vom Betriebssystem wählen lassen.
    if err != OK:
        return fail("ENet-Server: " + error_string(err))
    err = client.create_client(LOCAL, server.host.get_local_port())
    if err != OK:
        return fail("ENet-Client: " + error_string(err))

func add_box(body: PhysicsBody3D, size: Vector3, start: Vector3) -> void:
    var collider := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = size
    collider.shape = box
    body.add_child(collider)
    body.position = start
    root.add_child(body)

func _physics_process(delta: float) -> bool:
    if failed or tick >= TICKS:
        return false
    tick += 1
    if not is_equal_approx(delta, 1.0 / HZ):
        fail("Unerwartete Schrittweite.")
        return false
    var error := check_network()
    if error.is_empty():
        error = check_bodies()
    if not error.is_empty():
        fail(error)
    elif tick == TICKS:
        if not received or hits != TICKS * 8 * 4:
            fail("ENet-Zeitlimit oder fehlende Bodentreffer.")
        else:
            print("OK | ", tick, " Ticks | 8 Landungen | ", hits, " Bodentreffer | ENet lokal")
            quit(0)
    return false

func check_network() -> String:
    if client.get_connection_status() == MultiplayerPeer.CONNECTION_DISCONNECTED:
        return "ENet-Verbindung abgebrochen."
    server.poll()
    client.poll()
    if not sent and client.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
        client.set_target_peer(1)
        client.transfer_mode = MultiplayerPeer.TRANSFER_MODE_RELIABLE
        if client.put_packet(MESSAGE.to_utf8_buffer()) != OK:
            return "ENet-Senden fehlgeschlagen."
        sent = true
    if server.get_available_packet_count() > 0:
        if received or server.get_packet_peer() != client.get_unique_id():
            return "Unerwarteter Absender oder doppelte Nachricht."
        if server.get_packet().get_string_from_utf8() != MESSAGE:
            return "Falsche Testnachricht."
        received = true
    return ""

func check_bodies() -> String:
    var space := root.world_3d.direct_space_state
    for body in bodies:
        if not body.global_transform.is_finite() or not body.linear_velocity.is_finite() \
                or not body.angular_velocity.is_finite():
            return "Ungültiger Körperzustand."
        if tick == TICKS and (body.linear_velocity.length() > 0.1 \
                or absf(body.global_position.y - 0.4) > 0.03):
            return "Landung außerhalb der Toleranz."
        for mount in WHEELS:
            # Start im Chassis. Ohne RID-Ausschluss würde der Strahl das eigene Auto treffen.
            var origin := body.to_global(mount)
            var ray := PhysicsRayQueryParameters3D.create(origin, origin + Vector3.DOWN * 4, 1, [body.get_rid()])
            ray.hit_from_inside = true
            var hit := space.intersect_ray(ray)
            if hit.is_empty() or hit.collider != ground:
                return "Boden verfehlt."
            var distance: float = origin.distance_to(hit.position)
            if not is_finite(distance) or absf(hit.position.y) > 0.005:
                return "Ungültiger Bodentreffer."
            if tick == TICKS and absf(distance - 0.4) > 0.03:
                return "Abstand des Radpunkts außerhalb der Toleranz."
            hits += 1
    return ""

func fail(reason: String) -> void:
    failed = true
    printerr("FEHLER bei Tick ", tick, " – ", reason)
    quit(1)

func _finalize() -> void:
    client.close()
    server.close()
    if is_instance_valid(ground) and not ground.is_inside_tree():
        ground.free()
