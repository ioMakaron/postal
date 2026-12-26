class_name ParcelSpec extends Resource
@export var title:String
@export var kg:float
@export var size:Vector3
@export var fragile:=false
# Maximum mass supported by the sealed carton above this address.
var top_limit:=0.0
@export var upright:=false
@export var expiry:=0.0
const DATA:=[
	["Малая",3,Vector3(.34,.29,.31)],["Средняя",8,Vector3(.51,.42,.42)],
	["Крупная",14,Vector3(.72,.56,.52)],["Стекло",4,Vector3(.41,.38,.33)],
	["Металл",29,Vector3(.56,.45,.48)],["Канистра",10,Vector3(.32,.5,.23)],
	["Молоко",6,Vector3(.42,.36,.38)],["Верх",9,Vector3(.43,.48,.37)],
	["Доска",18,Vector3(3,.18,.46)],["Холодильник",68,Vector3(.93,1.88,.87)]]
static func make(kind:int)->ParcelSpec:
	var s:=ParcelSpec.new()
	s.title=DATA[kind][0]
	s.kg=DATA[kind][1]
	s.size=DATA[kind][2]
	s.fragile=kind==3
	s.top_limit=0 if s.fragile else maxf(6,s.kg*2)
	s.upright=kind in [7,9]
	s.expiry=240 if kind==6 else 0
	return s