class_name Upgrades
## Mejoras que el equipo compra con el sueldo. Duran el resto de la semana.

const MOP: String = "mop"
const SQUEEGEE: String = "squeegee"
const PLUNGER: String = "plunger"
const SHOES: String = "shoes"
const SNEAKERS: String = "sneakers"
const BATTERY: String = "battery"
const FLASHLIGHT: String = "flashlight"
const CAMERAS: String = "cameras"

const CATALOG: Dictionary = {
	MOP: {"name": "Fregona industrial", "text": "Friega manchas y babas un 50 % más rápido.", "price": 130},
	SQUEEGEE: {"name": "Limpiacristales doble", "text": "Limpia los cristales un 50 % más rápido.", "price": 100},
	PLUNGER: {"name": "Desatascador de pistón", "text": "Cada golpe vale por dos.", "price": 70},
	SHOES: {"name": "Zapatos antideslizantes", "text": "Casi no resbaláis en suelo mojado. Los ladrones, sí.", "price": 110},
	SNEAKERS: {"name": "Zapatillas de correr", "text": "Corréis un 15 % más.", "price": 140},
	BATTERY: {"name": "Baterías grandes", "text": "El walkie y la linterna duran el doble.", "price": 120},
	FLASHLIGHT: {"name": "Linterna potente", "text": "Llega más lejos y espanta antes a los ladrones.", "price": 150},
	CAMERAS: {"name": "Más cámaras", "text": "La garita pasa de 3 a 6 cámaras de seguridad.", "price": 100},
}

const CLEANING_SPEED: float = 1.5
const PLUNGER_HITS: int = 2
const SLIP_FACTOR: float = 0.15
const SPRINT_FACTOR: float = 1.15
const BATTERY_FACTOR: float = 2.0
const FLASHLIGHT_REACH_FACTOR: float = 1.5
const FLASHLIGHT_SCARE_FACTOR: float = 1.6


static func price(id: String) -> int:
	return int(CATALOG[id]["price"])


static func display_name(id: String) -> String:
	return CATALOG[id]["name"]
