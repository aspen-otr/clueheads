extends Node2D

#@onready var board_visuals: TileMapLayer = $"res://game_board/board_visuals.png"


var board_grid: Array = []
var board_width: int
var board_height: int

var active_rooms: Array[Room] 
var spawn_tile_coords: Array
var active_players: Array[Player]
var current_player: int = 0
var current_player_path_length = 0
var npc_highlight_target: Array = []

var secret_passage_rooms: Array[Array]

var tile_size: float = 0.0
var offset_x: float = 0.0
var offset_y: float = 0.0
var hovered_tile_coords: Array = [-1, -1]

@onready var game: Game = get_parent()
var default_font: Font = Control.new().get_theme_font("font")

const ROOM_COLORS = {
	Board_tile.ROOM_TYPE.NONE: Color(0.0, 0.0, 0.0, 1.0),       
	Board_tile.ROOM_TYPE.HALLWAY: Color(0.877, 0.843, 0.74, 1.0),    
	Board_tile.ROOM_TYPE.DOOR: Color(0.85, 0.35, 0.25),       
	Board_tile.ROOM_TYPE.KITCHEN: Color(0.25, 0.55, 0.75),    
	Board_tile.ROOM_TYPE.BILLIARD: Color(0.20, 0.60, 0.35),   
	Board_tile.ROOM_TYPE.BALLROOM: Color(0.65, 0.40, 0.75),   
	Board_tile.ROOM_TYPE.CONSERVATORY: Color(0.30, 0.70, 0.65),
	Board_tile.ROOM_TYPE.LIBRARY: Color(0.65, 0.50, 0.35),    
	Board_tile.ROOM_TYPE.STUDY: Color(0.45, 0.55, 0.65),      
	Board_tile.ROOM_TYPE.HALL: Color(0.80, 0.60, 0.20),       
	Board_tile.ROOM_TYPE.DINING: Color(0.70, 0.30, 0.30),     
	Board_tile.ROOM_TYPE.LOUNGE: Color(0.85, 0.55, 0.30),     
	Board_tile.ROOM_TYPE.STAIRCASE: Color(0.245, 0.245, 0.245, 1.0)   
}
const ROOM_NAMES = {
	Board_tile.ROOM_TYPE.KITCHEN: "KITCHEN",
	Board_tile.ROOM_TYPE.BILLIARD: "BILLIARD",
	Board_tile.ROOM_TYPE.BALLROOM: "BALLROOM",
	Board_tile.ROOM_TYPE.CONSERVATORY: "CONSERVATORY",
	Board_tile.ROOM_TYPE.LIBRARY: "LIBRARY",
	Board_tile.ROOM_TYPE.STUDY: "STUDY",
	Board_tile.ROOM_TYPE.HALL: "HALL",
	Board_tile.ROOM_TYPE.DINING: "DINING",
	Board_tile.ROOM_TYPE.LOUNGE: "LOUNGE",
	Board_tile.ROOM_TYPE.STAIRCASE: "STAIRS"
}

const PLAYER_COLORS = {
	Card.Suspect.MissScarlett: Color.RED,
	Card.Suspect.ColonelMustard: Color.YELLOW,
	Card.Suspect.ProfessorPlum: Color.PURPLE,
	Card.Suspect.MrGreen: Color.GREEN,
	Card.Suspect.MrsPeacock: Color.BLUE,
	Card.Suspect.DrOrchid: Color.HOT_PINK
}

func get_room_by_type(target_type: Board_tile.ROOM_TYPE) -> Room:
	for current_room in active_rooms:
		if (current_room.room_type == target_type):
			return current_room
			
	return null
func get_tile(cords: Array) -> Board_tile:
	if cords[0] >= 0 and cords[0] < board_width and cords[1] >= 0 and cords[1] < board_height:
		return board_grid[cords[0]][cords[1]]
	return null



func move_player(p_player: int, destination: Array):
	var p_player_coords
	if (active_players[p_player].player_coords != [-1,-1]):
		p_player_coords = active_players[p_player].player_coords
		board_grid[p_player_coords[0]][p_player_coords[1]].occupied_by = -1
	board_grid[destination[0]][destination[1]].occupied_by = p_player
	active_players[p_player].player_coords = destination
	active_players[p_player].current_room = Card.generate_room_card(get_tile(destination).room_type)
	active_players[p_player].current_room_object = get_room_by_type(get_tile(destination).room_type)

func change_Board_tile(coords: Array, p_Board_tile: Board_tile ) -> void:
	var x = coords[0] + p_Board_tile.tile_x
	var y = coords[1] + p_Board_tile.tile_y
	
	if (x >= 0 and x < board_width and y >= 0 and y < board_height):
			board_grid[x][y].room_type = p_Board_tile.room_type
			board_grid[x][y].is_spawn_tile =  p_Board_tile.is_spawn_tile
			
	
		

func add_room_to_grid(added_room: Room) -> void:
	active_rooms.append(added_room)
	for i in range(added_room.room_grid.size()):
		for k in range(added_room.room_grid[i].size()):
			var added_Board_tile: Board_tile = added_room.get_room_tile([i, k])
			var target_coords = [added_room.room_coords[0], added_room.room_coords[1]]
			change_Board_tile(target_coords, added_Board_tile)
	for i in range(added_room.doors.size()):
		var door_coords: Array = added_room.doors[i]
		if door_coords[0] >= 0 and door_coords[0] < board_width and door_coords[1] >= 0 and door_coords[1] < board_height:
			board_grid[door_coords[0]][door_coords[1]].room_type = Board_tile.ROOM_TYPE.DOOR

#adds a spawn tile at the coords given. Spawn tile can 
#be at any viable location on the board. the function takes 
#the Room type of the tile that you want to make a spawn tile, 
#and uses that Room type to construct a new spawn tile object to 
#replace the one at the coords given
func add_spawn_tile(coords: Array) -> void :
	var target_tile_room_type: Board_tile.ROOM_TYPE = get_tile(coords).room_type
	spawn_tile_coords.append(coords)
	var spawn_tile = Board_tile.new(0, 0, true, true, target_tile_room_type)
	change_Board_tile(coords, spawn_tile)
	
func setup_board_grid():
	board_grid.clear()
	for x in range(board_width):
		var column = []
		for y in range(board_height):
			column.append(Board_tile.new(x, y, false, true, Board_tile.ROOM_TYPE.HALLWAY))
		board_grid.append(column)

func add_board1_spawn_tiles():
	add_spawn_tile([9, 0])
	add_spawn_tile([14, 0])
	add_spawn_tile([0, 5])
	add_spawn_tile([0, 18])
	add_spawn_tile([23, 6])
	add_spawn_tile([23, 17])
	add_spawn_tile([16, 23])
	add_spawn_tile([7, 23])

func add_secret_passages():
	var tile: Board_tile = get_tile([board_width-1, board_height-1])
	var secret_passage_door1: Room = get_room_by_type(tile.room_type)
	tile = get_tile([0, 0])
	var secret_passage_door2: Room = get_room_by_type(tile.room_type)
	secret_passage_rooms.append([secret_passage_door1, secret_passage_door2])
	tile = get_tile([0, board_height-1])
	secret_passage_door1 = get_room_by_type(tile.room_type)
	tile = get_tile([board_width-1, 0])
	secret_passage_door2 = get_room_by_type(tile.room_type)
	secret_passage_rooms.append([secret_passage_door1, secret_passage_door2])
func check_valid_secret_passage(player_coords: Array) -> int:
	var player_tile: Board_tile = get_tile(player_coords)
	var player_room: Room = get_room_by_type(player_tile.room_type)
	for i in range(len(secret_passage_rooms)):
		var room_index = secret_passage_rooms[i].find(player_room)
		if (room_index != -1):
			room_index = 1 - room_index
			return active_rooms.find(secret_passage_rooms[i][room_index])
	return -1
	
func initialize_board1() -> void:
	board_height = 24
	board_width = 24
	setup_board_grid()
	
	var conservatory_room = Room.create(0, 0, Board_tile.ROOM_TYPE.CONSERVATORY)
	add_room_to_grid(conservatory_room)
	var billiard_room = Room.create(0, 7, Board_tile.ROOM_TYPE.BILLIARD)
	add_room_to_grid(billiard_room)
	var library_room = Room.create(0, 13, Board_tile.ROOM_TYPE.LIBRARY)
	add_room_to_grid(library_room)
	var study_room = Room.create(0, 20, Board_tile.ROOM_TYPE.STUDY)
	add_room_to_grid(study_room)
	var ballroom_room = Room.create(8, 0, Board_tile.ROOM_TYPE.BALLROOM)
	add_room_to_grid(ballroom_room)
	var kitchen_room = Room.create(18, 0, Board_tile.ROOM_TYPE.KITCHEN)
	add_room_to_grid(kitchen_room)
	var dining_room = Room.create(16, 8, Board_tile.ROOM_TYPE.DINING)
	add_room_to_grid(dining_room)
	var lounge_room = Room.create(18, 18, Board_tile.ROOM_TYPE.LOUNGE)
	add_room_to_grid(lounge_room)
	var hall_room = Room.create(9, 17, Board_tile.ROOM_TYPE.HALL)
	add_room_to_grid(hall_room)
	var staircase = Room.create(9, 9, Board_tile.ROOM_TYPE.STAIRCASE)
	add_room_to_grid(staircase)
	add_board1_spawn_tiles()
	add_secret_passages()


func initialize_board2() -> void:
	board_height = 6
	board_width = 30
	setup_board_grid()
	
	var conservatory_room = Room.create(-2, -2, Board_tile.ROOM_TYPE.CONSERVATORY)
	add_room_to_grid(conservatory_room)
	var billiard_room = Room.create(5, -2, Board_tile.ROOM_TYPE.BILLIARD)
	add_room_to_grid(billiard_room)
	var library_room = Room.create(0, 4, Board_tile.ROOM_TYPE.LIBRARY)
	add_room_to_grid(library_room)
	var study_room = Room.create(24, 4, Board_tile.ROOM_TYPE.STUDY)
	add_room_to_grid(study_room)
	var ballroom_room = Room.create(12, -4, Board_tile.ROOM_TYPE.BALLROOM)
	add_room_to_grid(ballroom_room)
	var kitchen_room = Room.create(18, 0, Board_tile.ROOM_TYPE.KITCHEN)
	add_room_to_grid(kitchen_room)



func valid_targets(p_player: int, die_roll: int) -> Array:
	var valid: Array
	var player_coords: Array = active_players[p_player].player_coords
	
	var min_x: int = max(0, player_coords[0] - die_roll)
	var max_x: int = min(board_width - 1, player_coords[0] + die_roll)
	var min_y: int = max(0, player_coords[1] - die_roll)
	var max_y: int = min(board_height - 1, player_coords[1] + die_roll)
	
	for i in range(min_x, max_x+1):
		for j in range(min_y, max_y+1):
			if ([i, j] == player_coords):
				continue

			var tile = get_tile([i, j])
			if (tile == null or not tile.is_valid):
				continue
			
			if (get_tile([i, j]).is_valid):
				var tile_room_type = tile.room_type
				if (tile_room_type == Board_tile.ROOM_TYPE.HALLWAY or tile_room_type == Board_tile.ROOM_TYPE.DOOR):
					var path: Array = find_path(player_coords, [i, j])
					if (not path.is_empty() and path.size() <= die_roll):
						valid.append([i, j])
	return valid

func return_euclidian_dist(x1:int, y1:int, x2:int, y2:int):
	return sqrt((x1 - x2) ** 2 + (y1 - y2) ** 2)

func find_path(start_coords: Array, target_coords: Array) -> Array:
	if (start_coords == target_coords): 
		return [start_coords]
	var target_tile = get_tile(target_coords)
	var start_tile = get_tile(start_coords)
	if (target_tile.room_type == Board_tile.ROOM_TYPE.STAIRCASE):
		return [start_coords]
	if (start_tile.room_type != Board_tile.ROOM_TYPE.HALLWAY and start_tile.room_type != Board_tile.ROOM_TYPE.DOOR):
		var starting_room: Room = null
		for room in active_rooms:
			if (room.room_type == start_tile.room_type):
				starting_room = room
				break
		if (starting_room != null and starting_room.doors.size() > 0):
			var closest_door: Array = []
			var min_distance: float = INF
			for i in range(len(starting_room.doors)):
				var door_tile = get_tile(starting_room.doors[i])
				if (door_tile != null and door_tile.is_valid and (door_tile.occupied_by == -1 or starting_room.doors[i] == start_coords)):
					var distance_sq = return_euclidian_dist(starting_room.doors[i][0], starting_room.doors[i][1], target_coords[0], target_coords[1])
					if (distance_sq < min_distance):
						min_distance = distance_sq
						closest_door = starting_room.doors[i]
			if (closest_door.is_empty()):
				return []
			start_coords = closest_door
			start_tile = get_tile(start_coords)
	if (target_tile.room_type != Board_tile.ROOM_TYPE.HALLWAY ):
		var target_room: Room = null
		for room in active_rooms:
			if (room.room_type == target_tile.room_type):
				target_room = room
				break
		
		if (target_room != null and target_room.doors.size() > 0):
			var closest_door: Array = []
			var min_distance: float = INF
			for i in range(len(target_room.doors)):
				var door_tile = get_tile(target_room.doors[i])
				if (door_tile != null and door_tile.is_valid and (door_tile.occupied_by == -1 or target_room.doors[i] == start_coords)):
					var distance_sq = return_euclidian_dist(start_coords[0], start_coords[1], target_room.doors[i][0], target_room.doors[i][1])
					if (distance_sq < min_distance):
						min_distance = distance_sq
						closest_door = target_room.doors[i]
			
			if (closest_door.is_empty()):
				return []
			target_coords = closest_door
			target_tile = get_tile(target_coords)
		
	
		
	if (target_tile == null or not target_tile.is_valid): 
		return []
	if (target_tile.room_type == Board_tile.ROOM_TYPE.STAIRCASE): 
		return [start_coords]
		
	var queue: Array = [{"coords": start_coords, "path": []}]
	var visited: Dictionary = {}
	visited[str(start_coords)] = true
	var directions = [[0, 1], [0, -1], [-1, 0], [1, 0]]
	while (queue.size() > 0):
		var current = queue.pop_front()
		var current_coords = current["coords"]
		var current_path = current["path"]
		if (current_coords[0] == target_coords[0] and current_coords[1] == target_coords[1]):
			
			return current_path
			
			
		for direction in directions:
			var next_coords = [current_coords[0] + direction[0], current_coords[1] + direction[1]]
			var coord_string = str(next_coords)
			if (not visited.has(coord_string)):
				var next_tile = get_tile(next_coords)
				if next_tile != null and next_tile.is_valid:
					if (next_tile.room_type == Board_tile.ROOM_TYPE.HALLWAY or next_tile.room_type == Board_tile.ROOM_TYPE.DOOR) and next_tile.occupied_by == -1:
						
						visited[coord_string] = true
						
						var new_path = current_path.duplicate()
						new_path.append(next_coords)
						queue.append({"coords": next_coords, "path": new_path})
	return []

func highlight_path(target_coords: Array):
	var screen_x = target_coords[0] * tile_size + offset_x
	var screen_y = (board_height - 1 - target_coords[1]) * tile_size + offset_y
	var target_tile = get_tile(target_coords)
	var secret_passage_index: int
	if (target_tile != null):
		#cursor will not highlight over the staircase because players cant move to the staircase
		if (target_tile.room_type != Board_tile.ROOM_TYPE.STAIRCASE):
			if (target_coords != active_players[current_player].player_coords):
				var start_coords = active_players[current_player].player_coords
				var path = find_path(start_coords, target_coords)
				secret_passage_index = check_valid_secret_passage(start_coords)
				
				if !(path.is_empty()):
					current_player_path_length = len(path)
				else:
					current_player_path_length = 1000
				
				if (game.last_roll_total+1 >= current_player_path_length):
					for i in range(current_player_path_length):
						var path_coords = path[i]
						var path_screen_x = path_coords[0] * tile_size + offset_x
						var path_screen_y = (board_height - 1 - path_coords[1]) * tile_size + offset_y
						var cell_rect = Rect2(path_screen_x, path_screen_y, tile_size, tile_size)
						draw_rect(cell_rect, Color(0.0, 1.0, 0.0, 0.494), true)
						draw_rect(cell_rect, Color.BLACK, false, 1.0)
					if (target_tile.room_type == Board_tile.ROOM_TYPE.HALLWAY):
						var cell_rect = Rect2(screen_x, screen_y, tile_size, tile_size)
						draw_rect(cell_rect, Color(0.0, 1.0, 0.0, 1.0), true)
						draw_rect(cell_rect, Color.BLACK, false, 1.0)
						
					
				else:
					var cell_rect = Rect2(screen_x, screen_y, tile_size, tile_size)
					draw_rect(cell_rect, Color(0.992, 0.0, 0.0, 1.0), true)
					draw_rect(cell_rect, Color.BLACK, false, 1.0)
				
				var hovered_room: Room = get_room_by_type(target_tile.room_type)
				if (hovered_room != null):
					if (hovered_room.room_type != Board_tile.ROOM_TYPE.HALLWAY):
						
						var base_x = hovered_room.room_coords[0]
						var base_y = hovered_room.room_coords[1]
						
						for x in range(hovered_room.room_width):
							for y in range(hovered_room.room_height):
								if ([x, y] not in hovered_room.hallway_tiles):
									var grid_x = base_x + x
									var grid_y = base_y + y
									
									screen_x = grid_x * tile_size + offset_x
									screen_y = (board_height - 1 - grid_y) * tile_size + offset_y
									
									var cell_rect = Rect2(screen_x, screen_y, tile_size, tile_size)
									
									if (game.last_roll_total+1 >= current_player_path_length or active_rooms.find(hovered_room) == secret_passage_index):
										draw_rect(cell_rect, Color(0.165, 1.0, 0.027, 1.0), true)
									else:
										draw_rect(cell_rect, Color(0.992, 0.0, 0.0, 1.0), true)
									draw_rect(cell_rect, Color.BLACK, false, 1.0)
				
				
func show_npc_path(target_coords: Array) -> void:
	npc_highlight_target = target_coords
	queue_redraw()
func clear_npc_path() -> void:
	npc_highlight_target = []
	queue_redraw()
				

func _input(event: InputEvent) -> void:
	if (game.awaiting_player_move and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed):
		if (hovered_tile_coords[0] != -1 and hovered_tile_coords[1] != -1):
			var clicked_tile = get_tile(hovered_tile_coords)
			if (clicked_tile != null and clicked_tile.is_valid):
				if (clicked_tile.room_type != Board_tile.ROOM_TYPE.STAIRCASE):
					if (clicked_tile.occupied_by == -1):
						var clicked_tile_room: Room = get_room_by_type(clicked_tile.room_type)
						var valid_secret_passage: bool = false
						if (active_rooms.find(clicked_tile_room) == check_valid_secret_passage(active_players[current_player].player_coords)):
							if (active_rooms.find(clicked_tile_room) != -1 and check_valid_secret_passage(active_players[current_player].player_coords) != -1):
								valid_secret_passage = true
						if (game.last_roll_total+1 >= current_player_path_length or valid_secret_passage == true):
							move_player(current_player, hovered_tile_coords)
							queue_redraw()
							game.complete_current_move()

func _process(_delta: float) -> void:
	if (tile_size <= 0): 
		return 
	
	var local_mouse: Vector2 = get_local_mouse_position()
		
		
	var grid_x: int = floor((local_mouse.x - offset_x) / tile_size)
	var grid_y: int = board_height - 1 - floor((local_mouse.y - offset_y) / tile_size)
		
	var current_hover= [1, -1]

	# Validate bounds
	if (grid_x >= 0 and grid_x < board_width and grid_y >= 0 and grid_y < board_height):
		current_hover = [grid_x, grid_y]
		
	#  update state and redraw if the hover location changed
	if (current_hover != hovered_tile_coords):
		if (hovered_tile_coords[0] != -1):
			board_grid[hovered_tile_coords[0]][hovered_tile_coords[1]].is_hovered = false
			
		if (current_hover[0] != -1):
			board_grid[current_hover[0]][current_hover[1]].is_hovered = true
			
		hovered_tile_coords = current_hover
		queue_redraw()

func _draw() -> void:
	if board_width == 0 or board_height == 0:
		return

	#var window_size: Vector2i = get_window().size
	#tile_size = 24
	#offset_x = (window_size.x / 10)- (tile_size * board_width)/16
	#offset_y = (window_size.y / 5) - (tile_size * board_height)/2
	#offset_x = -board_width/2*tile_size
	#offset_y = -board_width/2*tile_size



	var window_size: Vector2i = get_viewport_rect().size
	const SHEET_WIDTH_RATIO: float = 1.0 / 2.5
	const HAND_WIDTH_RATIO: float = 1.0 / 5.0
	
	var left_reserved: float = window_size.x * SHEET_WIDTH_RATIO
	var right_reserved: float = window_size.x * HAND_WIDTH_RATIO

	var availible_width: float = max(1.0, window_size.x - left_reserved - right_reserved )
	var availible_height: float = max(1.0, window_size.y )
	
	tile_size = min(availible_width / float(board_width), availible_height / float(board_height))
	var board_pixel_width: float = tile_size * board_width
	var board_pixel_height: float = tile_size * board_height
	offset_x = left_reserved + (availible_width - board_pixel_width) * 0.5
	offset_y = (availible_height - board_pixel_height) * 0.5


#draw board
	for x in range(board_width):
		for y in range(board_height):
			var current_tile: Board_tile = board_grid[x][y]
			if (current_tile.is_valid == true):
				var fill_color: Color
				if (current_tile.is_spawn_tile == false):
					fill_color = ROOM_COLORS.get(current_tile.room_type, Color.BLACK)
				else:
					fill_color =  Color(1.0, 0.0, 0.8, 1.0)
				# flip y axis
				var screen_x = x * tile_size + offset_x
				var screen_y = (board_height - 1 - y) * tile_size + offset_y
				var cell_rect = Rect2i(screen_x, screen_y, tile_size, tile_size)

				draw_rect(cell_rect, fill_color, true)
				draw_rect(cell_rect, Color.BLACK, false, 1.0)


	if not npc_highlight_target.is_empty():
		highlight_path(npc_highlight_target)
	elif game.awaiting_player_move:
			highlight_path(hovered_tile_coords)

	#draw players
	for i in range(len(active_players)):
		var p_player_coords = active_players[i].player_coords
		
		# 1. Calculate the top-left corner of the tile
		var tile_left = p_player_coords[0] * tile_size + offset_x
		var tile_top = (board_height - 1 - p_player_coords[1]) * tile_size + offset_y
		
		# 2. Add half the tile size to find the exact center of the cell
		var center_x = tile_left + (tile_size / 2.0)
		var center_y = tile_top + (tile_size / 2.0)
		
		# 3. Draw the circle using the centered coordinates
		draw_circle(Vector2(center_x, center_y), tile_size / 3.0, active_players[i].player_color)
		
	#align Labels
	for current_room in active_rooms:
		if (not ROOM_NAMES.has(current_room.room_type)):
			continue

		var room_text: String = ROOM_NAMES[current_room.room_type]

		
		var center_board_x = current_room.room_coords[0] + (current_room.room_width / 2.0)
		var center_board_y = current_room.room_coords[1] + (current_room.room_height / 2.0)

		
		var global_pixel_x = (center_board_x * tile_size) + offset_x
		var global_pixel_y = ((board_height - 1 - center_board_y) * tile_size) + offset_y

		var font_size = 14
		var text_size = default_font.get_string_size(room_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
		var label_position = Vector2(global_pixel_x - (text_size.x / 2.0), global_pixel_y + (text_size.y / 4.0))

		draw_string(default_font, label_position, room_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.WHITE)

func _ready():
	initialize_board1()
