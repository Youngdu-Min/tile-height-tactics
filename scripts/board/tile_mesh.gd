class_name TileMesh
extends RefCounted
## 타일 기둥 메시. 맨 위는 풀+흙 블록, 그 아래는 층마다 흙 블록이고 윗면이 원점에 온다.

const GRASS: PackedScene = preload("res://assets/models/kaykit_blocks/dirt_with_grass.gltf")
const DIRT: PackedScene = preload("res://assets/models/kaykit_blocks/dirt.gltf")
## 원본 블록은 가운데가 원점이고 한 변이 2다. 풀과 돌멩이는 그 밖으로 조금 튀어나온다.
const BLOCK_SIZE: float = 2.0
## 이보다 바깥은 모서리를 깎은 자리다.
const FLAT_EDGE: float = 0.89


static func build(level_height: float, level_count: int) -> ArrayMesh:
	var surface: SurfaceTool = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for level: int in level_count:
		_add_block(surface, GRASS if level == 0 else DIRT, level, level_height)
	surface.index()
	return surface.commit()


## 다른 블록에 덮이는 윗면과 아랫면은 뺀다. 남기면 블록이 반투명해질 때 속이 비친다.
static func _add_block(surface: SurfaceTool, scene: PackedScene, level: int, level_height: float) -> void:
	var root: Node = scene.instantiate()
	var model: MeshInstance3D = root.find_children("*", "MeshInstance3D", true, false)[0]
	var arrays: Array = model.mesh.surface_get_arrays(0)
	root.free()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var size: Vector3 = Vector3(1.0, level_height, 1.0) / BLOCK_SIZE
	var top: Vector3 = Vector3.DOWN * level_height * (level + 0.5)
	for index: int in range(0, indices.size(), 3):
		var corners: Array[int] = [indices[index], indices[index + 1], indices[index + 2]]
		if corners.all(func(corner: int) -> bool: return _is_covered(vertices[corner], level > 0)):
			continue
		for corner: int in corners:
			surface.set_normal((normals[corner] / size).normalized())
			surface.set_uv(uvs[corner])
			surface.add_vertex(vertices[corner] * size + top)


static func _is_covered(vertex: Vector3, has_block_above: bool) -> bool:
	return (vertex.y < -FLAT_EDGE or (has_block_above and vertex.y > FLAT_EDGE)) and maxf(absf(vertex.x), absf(vertex.z)) < 0.96
