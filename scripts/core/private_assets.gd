class_name PrivateAssets
extends RefCounted
## 공개 에셋 경로 → 그것을 대신할 유료 에셋 경로(res://assets_private/...). 유료 파일이 없으면 공개 에셋을 쓴다.

const PAID: Dictionary[String, String] = {}


static func pick(free_path: String) -> String:
	var paid_path: String = PAID.get(free_path, "")
	return paid_path if not paid_path.is_empty() and ResourceLoader.exists(paid_path) else free_path
