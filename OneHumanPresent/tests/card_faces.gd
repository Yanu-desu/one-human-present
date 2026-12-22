extends SceneTree

const Face=preload("res://ui/card_face.gd")
const Titles=preload("res://ui/card_titles.gd")
const Incidents=preload("res://rules/incidents.gd")
const Console=preload("res://ui/console.gd")
var failures=0

func check(ok:bool,message:String):
	if not ok:
		failures+=1
		push_error(message)

func _initialize():
	call_deferred("run")

# Use the real HUD font to check the printed deck against the incident data.
func run():
	var hud=Console.new()
	root.add_child(hud)
	var count=0
	for who in Incidents.CASES:
		var cases=Incidents.CASES[who]
		var faces=Titles.FACES.get(who,[])
		check(faces.size()==cases.size(),"Missing card designs for "+who)
		var permutations=[]
		for i in mini(cases.size(),faces.size()):
			var incident=cases[i]
			var hand=faces[i]
			var motifs=[]
			var names=[]
			check(hand.size()==incident.cards.size(),"Wrong hand size for "+incident.title)
			# Hand slots are shuffled. Match each design to the source rank.
			for rank in mini(hand.size(),incident.cards.size()):
				var design=hand[rank]
				var action=incident.cards[rank][0]
				check(not design[0].strip_edges().is_empty() and not names.has(design[0]),"Missing or duplicate name in "+incident.title)
				check(Face.PLATES.has(design[1]) and not motifs.has(design[1]),"Unknown or repeated print in "+incident.title)
				names.append(design[0])
				motifs.append(design[1])
				# Measure each caption against both available text boxes.
				for large in [false,true]:
					var fs=Face.type_size(hud.heavy,action,large)
					var size=hud.heavy.get_multiline_string_size(action,HORIZONTAL_ALIGNMENT_LEFT,397,fs)
					check(size.x<=397 and size.y<=(230 if large else 156),"Text overflow in %s at %d px"%[design[0],fs])
				count+=1
			# Reject repeated art orders that could reveal the rank of a choice.
			check(not permutations.has(motifs),"Repeated source art order for "+who)
			permutations.append(motifs)
	var duel=preload("res://rules/duel.gd")
	var indices=[]
	for pool in duel.POOLS+[duel.TEXT]:
		for id in pool:
			var print_data=Face.Deck.CARDS.get(id,[])
			check(print_data.size()==2,"Missing ink card "+id)
			if print_data.size()!=2: continue
			check(not print_data[1].is_empty() and print_data[1]!=duel.describe(id),"Missing clue "+id)
			check(print_data[0] in range(39) and not indices.has(print_data[0]),"Invalid print "+id)
			indices.append(print_data[0])
	check(indices.size()==39 and Face.ART.get_size()==Face.TILE*Vector2(7,6),"Complete ink deck")
	check(count==72,"Incomplete deck")
	print("Card faces: 39 ink cards and %d actions, normal and large, %d failures"%[count,failures])
	quit(1 if failures else 0)
