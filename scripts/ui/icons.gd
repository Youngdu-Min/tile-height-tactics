class_name Icons
extends RefCounted
## 행동 이름 → 아이콘·이름·설명

const TEXTURES: Dictionary[StringName, Texture2D] = {
	&"move": preload("res://assets/icons/move.svg"), &"marksman": preload("res://assets/icons/marksman.svg"),
	&"strike": preload("res://assets/icons/strike.svg"),
	&"binder": preload("res://assets/icons/binder.svg"), &"sapper": preload("res://assets/icons/sapper.svg"),
	&"raise": preload("res://assets/icons/raise.svg"), &"lower": preload("res://assets/icons/lower.svg"),
	&"shift": preload("res://assets/icons/shift.svg"), &"bolt": preload("res://assets/icons/bolt.svg"),
	&"boltII": preload("res://assets/icons/bolt_ii.svg"), &"chainBolt": preload("res://assets/icons/chain_bolt.svg"),
	&"bucket": preload("res://assets/icons/bucket.svg"), &"tsunami": preload("res://assets/icons/tsunami.svg"),
	&"quake1": preload("res://assets/icons/quake1.svg"), &"quake2": preload("res://assets/icons/quake2.svg"),
	&"flood": preload("res://assets/icons/ui_drop.svg"),
}


static func name_of(action_id: StringName) -> String:
	match action_id:
		&"move":
			return "이동"
		&"flood":
			return "홍수"
	return CardRules.NAMES[action_id] if CardRules.NAMES.has(action_id) else WeaponRules.NAMES[action_id]


static func tooltip_of(action_id: StringName) -> String:
	return "%s\n%s" % [name_of(action_id), HelpCatalog.action(action_id).what]
