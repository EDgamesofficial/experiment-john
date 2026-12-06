class_name JohnMapCatalog
extends RefCounted

const ZOMBIE_ARENA := 5

const ITEMS = [
 {"id":"lab","name":"Комната наблюдений","tag":"OBSERVATION / 01","detail":"Закрытая лаборатория · ровный пол","bounds":Rect2(-7.5,-9.5,15,19),"spawn":Vector3(0,0.05,6.5),"eye":Vector3(5.7,2.8,7.3),"target":Vector3(-1,1.8,-2),"color":Color("79cfc4")},
 {"id":"yard","name":"Полигон падений","tag":"DROP YARD / 02","detail":"Башня 14 м · лестницы · сбросы","bounds":Rect2(-21,-25,42,50),"spawn":Vector3(0,0.1,18),"eye":Vector3(20,17,23),"target":Vector3(-1,5,-5),"color":Color("d7b86e")},
 {"id":"warehouse","name":"Грузовой терминал","tag":"FREIGHT / 03","detail":"Контейнеры · проходы · галерея","bounds":Rect2(-19,-20,38,40),"spawn":Vector3(0,0.05,16),"eye":Vector3(6,3.1,15),"target":Vector3(-4,2,-8),"color":Color("d9996f")},
 {"id":"quarry","name":"Каменный карьер","tag":"QUARRY / 04","detail":"Скальные террасы · мост · подъёмы","bounds":Rect2(-22,-23,44,46),"spawn":Vector3(0,0.05,18),"eye":Vector3(7,3.4,15),"target":Vector3(0,3,-7),"color":Color("c9bd8b")},
 {"id":"sector","name":"Технический сектор","tag":"SECTOR / 05","detail":"Машинный зал · переходы · ниши","bounds":Rect2(-20,-21,40,42),"spawn":Vector3(0,0.05,18),"eye":Vector3(13,2.8,14),"target":Vector3(0,2,-10),"color":Color("82a9bf")},
 {"id":"zombies","name":"Арена зомби","tag":"CONTAINMENT / 06","detail":"Выживание · пять волн","bounds":Rect2(-17,-19,34,38),"spawn":Vector3(0,0.05,15),"eye":Vector3(11,6.8,16),"target":Vector3(-3,0.5,-5),"color":Color("d38a63")}
]
static func valid(index: int) -> int: return clampi(index,0,ITEMS.size()-1)
static func sites(index: int) -> Array[Vector3]:
 if index==0: return [Vector3(0,0,-3),Vector3(-2,0,-3),Vector3(2,0,-3),Vector3(-4,0,-5),Vector3(4,0,-5),Vector3(0,0,-6),Vector3(-2,0,-6),Vector3(2,0,-6)]
 return [Vector3(0,0,3),Vector3(-2,0,3),Vector3(2,0,3),Vector3(-3,0,6),Vector3(3,0,6),Vector3(0,0,9),Vector3(-3,0,9),Vector3(3,0,9)]
