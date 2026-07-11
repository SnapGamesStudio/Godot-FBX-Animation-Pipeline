@tool
extends EditorScenePostImport


# Add any extra FBX rigs here
const EXTRA_RIGS := [
	"SwordRIG",
	"ShieldRIG",
	"BowRIG",
	"GunRIG"
]


func _post_import(scene):

	print("Running FBX animation merge...")

	var players: Array[AnimationPlayer] = []

	find_animation_players(scene, players)

	for player in players:
		merge_animation_library(player)

	return scene



func find_animation_players(node: Node, result: Array):

	if node is AnimationPlayer:
		result.append(node)

	for child in node.get_children():
		find_animation_players(child, result)



func merge_animation_library(player: AnimationPlayer):

	var library: AnimationLibrary = player.get_animation_library("")

	if library == null:
		return


	var animations: PackedStringArray = library.get_animation_list()

	var groups: Dictionary = {}


	for anim_name in animations:

		var clean: String = clean_animation_name(anim_name)

		if not groups.has(clean):
			groups[clean] = []

		groups[clean].append(anim_name)



	for clean_name in groups:

		var list: Array = groups[clean_name]

		if list.size() <= 1:
			continue


		print("Merging:", list)


		# Player animation is always the master
		var master_name: String = str(list[0])

		for name in list:

			if str(name).contains("Player"):

				master_name = str(name)
				break



		var master: Animation = library.get_animation(master_name)

		if master == null:
			continue



		for name in list:

			if str(name) == master_name:
				continue



			var source: Animation = library.get_animation(str(name))

			if source == null:
				continue



			print("Adding rig tracks from:", name)


			copy_tracks(
				master,
				source
			)


			library.remove_animation(str(name))



		if master_name != clean_name:

			library.rename_animation(
				master_name,
				clean_name
			)



func clean_animation_name(name: String) -> String:

	var split: PackedStringArray = name.split("|")

	if split.size() > 1:
		return split[-1]

	return name



func copy_tracks(
	target: Animation,
	source: Animation
):

	for i in range(source.get_track_count()):

		var path: NodePath = source.track_get_path(i)
		var type: Animation.TrackType = source.track_get_type(i)

		var path_string: String = str(path)


		print(
			"Checking:",
			path_string
		)



		# Only copy extra rig tracks
		if not is_extra_rig(path_string):
			continue



		print(
			"Copying rig track:",
			path_string
		)



		var existing := find_track(
			target,
			path,
			type
		)



		# Replace old weapon track
		if existing != -1:
			target.remove_track(existing)



		var track: int = target.add_track(type)


		target.track_set_path(
			track,
			path
		)


		target.track_set_interpolation_type(
			track,
			source.track_get_interpolation_type(i)
		)


		target.track_set_interpolation_loop_wrap(
			track,
			source.track_get_interpolation_loop_wrap(i)
		)



		for key in range(source.track_get_key_count(i)):

			target.track_insert_key(
				track,
				source.track_get_key_time(i,key),
				source.track_get_key_value(i,key),
				source.track_get_key_transition(i,key)
			)



func is_extra_rig(path: String) -> bool:

	for rig in EXTRA_RIGS:

		if path.contains(rig):
			return true


	return false



func find_track(
	anim: Animation,
	path: NodePath,
	type: Animation.TrackType
) -> int:

	for i in range(anim.get_track_count()):

		if anim.track_get_path(i) == path \
		and anim.track_get_type(i) == type:

			return i


	return -1
