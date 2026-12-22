extends Node2D
## Printed once per deal, then shared between the hand and the desk.
const PRINT=preload("res://ui/shelter_cards.png")
const SIZE=Vector2i(486,860)
const ORIGINS=[Vector2(16,87),Vector2(521,87),Vector2(1026,87)]
const PLATES={"cable":0,"monitor":1,"ledger":2}
const INK=Color("181410")
const EDGE=[
	Vector2(0,24),Vector2(9,10),Vector2(25,0),Vector2(431,0),
	Vector2(486,55),Vector2(486,836),Vector2(478,850),Vector2(462,860),
	Vector2(24,860),Vector2(8,852),Vector2(0,837)]
var slot:int
var face:Array
var label:String
var original:bool
var large:bool
var face_down=false
const Deck=preload("res://ui/ink_deck.gd")
const ART=preload("res://ui/ink_deck.png")
const TILE=Vector2(360,630)
var duel_id=""
var forged=false
var back=Deck.CLOSED_EYE
var blocked:bool
var copied:bool
var header:Font
var body:Font

# Start with the artwork, replace the text where needed, then stamp the card status.
func _draw():
	if duel_id!="":
		var index=back if face_down else Deck.CARDS[duel_id][0]
		var offset=Vector2(index%7,floori(index/7.0))*TILE
		var coords=PackedVector2Array()
		for point in EDGE:
			coords.append((offset+Vector2.ONE+point/Vector2(SIZE)*(TILE-Vector2(2,2)))/ART.get_size())
		draw_colored_polygon(EDGE,Color.WHITE,coords,ART)
		if face_down: return
		if forged:
			paper(Rect2(144,789,38,32))
			draw_string(body,Vector2(144,814),"41",HORIZONTAL_ALIGNMENT_CENTER,38,23,INK)
	else:
		if face.is_empty(): return
		draw_classic()
	if copied: stamp("COPY",Color("205755"),-0.07,390)
	if blocked:
		draw_colored_polygon(EDGE,Color("17151277"))
		stamp("RULED OUT" if duel_id=="" else "LOCKED",Color("8b2316"),0.09,320)

func draw_classic():
	var origin=ORIGINS[PLATES[face[1]]]
	var uv=PackedVector2Array()
	for point in EDGE: uv.append((origin+point)/PRINT.get_size())
	draw_colored_polygon(EDGE,Color.WHITE,uv,PRINT)
	# The number always follows the slot, never the hidden quality of a defense.
	draw_texture_rect_region(PRINT,Rect2(26,32,101,95),Rect2(ORIGINS[slot]+Vector2(26,32),Vector2(101,95)))
	if not original:
		paper(Rect2(130,41,329,79))
		var fs=76
		while header.get_string_size(face[0],HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>313: fs-=1
		draw_string(header,Vector2(133,80+header.get_ascent(fs)-header.get_height(fs)/2),face[0],HORIZONTAL_ALIGNMENT_CENTER,312,fs,INK)
	if not original or large:
		paper(Rect2(22,611,412,162))
		var area=Rect2(30,613,397,156)
		if large:
			paper(Rect2(19,534,452,239))
			area=Rect2(30,541,397,230)
			draw_line(Vector2(19,534),Vector2(471,534),INK,4)
		var fs=type_size(body,label,large)
		var height=body.get_multiline_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,area.size.x,fs).y
		draw_multiline_string(body,Vector2(area.position.x,area.get_center().y-height/2+body.get_ascent(fs)),label,HORIZONTAL_ALIGNMENT_LEFT,area.size.x,fs,-1,INK)

# Fit the wrapped action text into the available paper area.
static func type_size(font:Font,text:String,big:bool)->int:
	var fs=47 if big else 40
	while fs>22 and font.get_multiline_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,397,fs).y>(230 if big else 156):
		fs-=1
	return fs

func paper(rect:Rect2):
	# Reuse the unprinted margin of the stock for variable-length captions.
	for x in range(0,int(rect.size.x),120):
		for y in range(0,int(rect.size.y),60):
			var tile=Vector2(minf(120,rect.size.x-x),minf(60,rect.size.y-y))
			draw_texture_rect_region(PRINT,Rect2(rect.position+Vector2(x,y),tile),Rect2(Vector2(292,792),tile))

func stamp(word:String,color:Color,angle:float,y:int):
	draw_set_transform(Vector2(243,y),angle)
	draw_rect(Rect2(-174,-44,348,88),Color("f0dab5"))
	draw_rect(Rect2(-167,-37,334,74),color,false,6)
	draw_string(header,Vector2(-160,23),word,HORIZONTAL_ALIGNMENT_CENTER,320,58,color)
	draw_set_transform(Vector2.ZERO)
