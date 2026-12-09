
extends RefCounted  # Inheriting RefCounted ensures automatic memory cleanup
class_name Board_tile # This registers the class globally in Godot

enum ROOM_TYPE {
	
	LIBRARY,
	KITCHEN,
	BILLIARD,
	STUDY,
	HALL,
	CONSERVATORY,
	DINING,
	LOUNGE,
	BALLROOM,
	STAIRCASE,
	NONE,
	DOOR,
	HALLWAY,
}



var tile_x: int
var tile_y: int
var room_type: ROOM_TYPE = ROOM_TYPE.NONE
var is_hovered: bool = false
var tile_size: int
var is_spawn_tile: bool = false

#determines whether or not the player is able to travel on them
var is_valid: bool = true
# Tracks if a player/clue is standing here
var occupied_by: int = -1

func _init(p_x: int, p_y: int, p_is_spawn_tile: bool = false, p_is_valid: bool = true, p_room_type: ROOM_TYPE = ROOM_TYPE.NONE) -> void:
	tile_x = p_x
	tile_y = p_y
	is_spawn_tile = p_is_spawn_tile
	room_type = p_room_type
	
	
