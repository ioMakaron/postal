extends Control
# Use only illustrations and paper details from the supplied Art03 sheets.
const INK:=Color("192f49")
const PAPER:=Color("f9e6c9")
const TITLES:={"Ведомость":"Грузовая ведомость","Экипировка":"Снаряжение","Квитанции":"Отчёт о доставке","Карта":"Карта района","Управление":"Настройки"}
var pictures:={}
var page:=""
var width:=0.0
var address:=""
var product:=0
var product_label:=""
var channel:=3
var contact:="Напарник"
var phone_charge:=100
var radio_charge:=100

func _ready()->void:
	mouse_filter=MOUSE_FILTER_IGNORE

func configure(which:String,w:float,_order:int,destination:String,item:int)->void:
	page=which
	width=w
	address=destination
	product=item
	queue_redraw()

func picture(key:String)->Texture2D:
	if not pictures.has(key):
		var path:="res://ui/"+key+".png"
		if ResourceLoader.exists(path):pictures[key]=load(path)
		else:pictures[key]=ImageTexture.create_from_image(Image.load_from_file(path))
	return pictures[key]

func region(key:String,r:Rect2)->Texture2D:
	var tex:=AtlasTexture.new()
	tex.atlas=picture(key)
	tex.region=r
	return tex

func patch(key:String,dst:Rect2,src:Rect2)->void:
	draw_texture_rect_region(picture(key),dst,src)

func panel(r:Rect2)->void:
	stationery(r)
	draw_header(r)

func stationery(r:Rect2)->void:
	draw_rect(r.grow(4),Color("30211888"))
	draw_rect(r,PAPER)
	# Reuse the neutral, unprinted margin of the portrait sheet as stationery grain.
	for x in range(0,int(r.size.x),134):
		for y in range(0,int(r.size.y),47):
			var tile:=Vector2(minf(134,r.size.x-x),minf(47,r.size.y-y))
			patch("02_editor",Rect2(r.position+Vector2(x,y),tile),Rect2(Vector2(83,832),tile))
	draw_rect(r,Color("fff0dd33"))
	if page not in ["Квитанции","Управление","Пауза","Ведомость","Карта"]:
		patch("02_editor",Rect2(r.end-Vector2(176,98),Vector2(160,84)),Rect2(390,820,201,104))
	draw_rect(r.grow(-3),Color("bc8d5f"),false,1)
	for y in range(94,int(r.size.y)-20,132):
		draw_circle(r.position+Vector2(13,y),6,Color("56331e"))
		draw_circle(r.position+Vector2(13,y),4,Color("211d18"))

func draw_header(r:Rect2)->void:
	patch("02_editor",Rect2(r.position+Vector2(33,23),Vector2(88,30)),Rect2(61,25,139,50))
	draw_line(r.position+Vector2(139,16),r.position+Vector2(139,62),INK,1)
	var title:String=TITLES.get(page,page).to_upper()
	var font:=get_theme_default_font()
	var sz:=30
	while sz>16 and font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x>r.size.x-175:sz-=1
	draw_string(font,r.position+Vector2(155,49),title,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,INK)
	draw_line(r.position+Vector2(30,75),r.position+Vector2(r.size.x-22,75),INK,1)

func _draw()->void:
	var h:=size.y-52
	var frame:=Rect2(0,0,size.x,h)
	var font:=get_theme_default_font()
	match page:
		"Главная":
			var k:=size.x/1586.0
			var y:=(size.y-992*k)*.5
			draw_texture_rect(picture("01_main"),Rect2(0,y,size.x,992*k),false)
			return
		"Заказы":
			patch("03_orders",Rect2(width,0,size.x-width,h),Rect2(613,0,973,930))
			draw_set_transform(Vector2(width+(size.x-width)*.434,h*.719),-.16,Vector2((size.x-width)/819,h/748))
			var tag:=Rect2(-52,-22,104,44)
			draw_rect(tag,PAPER)
			draw_rect(tag,INK,false,2)
			draw_string(font,tag.position+Vector2(0,tag.size.y*.62),address,HORIZONTAL_ALIGNMENT_CENTER,tag.size.x,21,INK)
			draw_set_transform(Vector2.ZERO)
		"Снабжение":
			patch("11_shop",Rect2(width,0,size.x-width,h),Rect2(562,0,1024,930))
			draw_set_transform(Vector2(width+(size.x-width)*.75,h*.356),.14,Vector2((size.x-width)/819,h/748))
			var tag:=Rect2(-79,-46,158,92)
			draw_rect(tag,PAPER)
			draw_rect(tag,INK,false,1)
			draw_string(font,tag.position+Vector2(0,tag.size.y*.39),"Со склада",HORIZONTAL_ALIGNMENT_CENTER,tag.size.x,22,INK)
			draw_string(font,tag.position+Vector2(0,tag.size.y*.73),product_label if product_label!="" else ["Кофе","Энергетик","Батончик","Протеин"][product],HORIZONTAL_ALIGNMENT_CENTER,tag.size.x,24,INK)
			draw_set_transform(Vector2.ZERO)
		"Блокнот":
			patch("10_notes",frame,Rect2(0,0,1586,928))
			for x in [.13,.50]:
				var sheet:=Rect2(size.x*x,h*.105,size.x*.366,h*.745)
				draw_rect(sheet,PAPER)
				for i in 13:draw_line(sheet.position+Vector2(6,35*i+30),sheet.position+Vector2(sheet.size.x-8,35*i+30),Color("8b786350"))
		"Квитанции":
			patch("12_receipt",frame,Rect2(0,0,1586,908))
			var r:=Rect2(size.x/2-320,8,640,h-16)
			panel(r)
			patch("12_receipt",Rect2(size.x/2-220,h-102,435,82),Rect2(469,676,638,148))
		"Связь":
			patch("09_radio",Rect2(width,0,size.x-width,h),Rect2(226,0,1110,930))
			var lcd:=Color("adbf52")
			var dark:=Color("303415")
			draw_set_transform(Vector2(width+(size.x-width)*.306,h*.354),-.055,Vector2((size.x-width)/819,h/748))
			draw_rect(Rect2(-84,-94,168,188),lcd)
			draw_string(font,Vector2(-69,-62),"Заряд   %d%%"%phone_charge,HORIZONTAL_ALIGNMENT_LEFT,-1,21,dark)
			draw_string(font,Vector2(-69,-22),"Контакты",HORIZONTAL_ALIGNMENT_LEFT,-1,25,dark)
			draw_rect(Rect2(-76,-7,152,39),dark)
			draw_string(font,Vector2(-69,20),contact,HORIZONTAL_ALIGNMENT_LEFT,-1,24,lcd)
			draw_string(font,Vector2(-69,64),"Почта",HORIZONTAL_ALIGNMENT_LEFT,-1,24,dark)
			draw_set_transform(Vector2(width+(size.x-width)*.695,h*.486),.14,Vector2((size.x-width)/819,h/748))
			draw_rect(Rect2(-60,-30,120,60),lcd)
			draw_string(font,Vector2(-60,-3),"Канал  %02d"%channel,HORIZONTAL_ALIGNMENT_CENTER,120,22,dark)
			draw_string(font,Vector2(-60,19),"%d%%"%radio_charge,HORIZONTAL_ALIGNMENT_CENTER,120,18,dark)
			draw_set_transform(Vector2.ZERO)
		"Карта":draw_rect(frame,Color("0f1a27ad"))
		"Ведомость","Экипировка","Личное дело":pass
		_:patch("01_main",Rect2(width,0,size.x-width,h),Rect2(575,0,1011,992))
	if page not in ["Квитанции","Блокнот","Карта"]:panel(Rect2(0,0,width,h))
	draw_rect(Rect2(0,h,size.x,52),Color("14263b"))
	draw_line(Vector2(0,h),Vector2(size.x,h),Color("dabc89"),1)
