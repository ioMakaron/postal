extends SceneTree
## Build with --headless --script res://campaign/valley/bake_forest.gd after any tree layout change.
## Run the same planting code as play. Do not recover instance transforms from
## the dummy RenderingServer, which returns identity transforms in headless mode.
const BLOCK=384
const ATLAS=["birch","birch_young","birch_twin","birch_bare","birch_bare_twin","birch_burnt",
	"pine","pine_young","pine_wind","spruce","spruce_young","larch",
	"autumn_tree","aspen","rowan","apple","aspen_bare","rowan_bare","oak_bare","apple_bare","willow_bare","elm_bare",
	"pine_burnt","spruce_burnt","hollow_burnt","oak_burnt","split_burnt","orchard_burnt","snag_burnt"]
var chunks={}
var counts={}
var total=0

func capture(origin:Vector3,id:String,transforms:Array,local_space:bool):
	var index=ATLAS.find(id)
	assert(index>=0)
	for t in transforms:
		var p:Vector3=t.origin+origin if local_space else t.origin
		var cell=Vector2i(floori(p.x/BLOCK),floori(p.z/BLOCK))
		if not chunks.has(cell):chunks[cell]=PackedFloat32Array()
		var data:PackedFloat32Array=chunks[cell]
		var s=snappedf(t.basis.y.length(),1./1024.)
		var angle=snappedf(atan2(t.basis.z.x,t.basis.z.z),1./512.)
		p=p.snapped(Vector3.ONE/128.)
		# Row-major instance basis with scale, translation and four custom channels.
		data.append_array(PackedFloat32Array([s,0.,0.,p.x-cell.x*BLOCK,0.,s,0.,p.y,0.,0.,s,p.z-cell.y*BLOCK,
			float(index),angle,0.,0.]))
		counts[id]=counts.get(id,0)+1
		total+=1

func _initialize():call_deferred("run")
func run():
	var v=load("res://campaign/valley/Valley.tscn").instantiate()
	root.add_child(v)
	v.process_mode=Node.PROCESS_MODE_DISABLED
	v.detail.record_trees=capture
	v.birches.record_trees=capture
	for site in v.sites.values():site.free()
	v.sites.clear()
	for i in v.places.size():v.build_site(i)
	for tile in v.tiles.values():tile.free()
	v.tiles.clear()
	for x in ceili(12000./v.SIZE):
		for z in ceili(8000./v.SIZE):
			var key=Vector2i(x,z)
			v.plant(key)
			v.tiles[key].free()
			v.tiles.erase(key)
	if counts.size()!=ATLAS.size():
		push_error(str(counts))
		quit(1)
		return
	if "--verify" in OS.get_cmdline_user_args():
		var stored=load("res://campaign/valley/forest.res")
		var cells=stored.get_meta("cells")
		var valid=cells.size()==chunks.size() and stored.get_meta("atlas")==ATLAS and stored.get_meta("counts")==counts
		for key in chunks:
			var item=cells.get(key,[])
			if item.size()!=2 or item[0]*16!=chunks[key].size() or item[1].decompress(item[0]*64,FileAccess.COMPRESSION_ZSTD)!=chunks[key].to_byte_array():
				push_error("Mismatch "+str(key))
				valid=false
				break
		print("Forest match ",valid," placements ",total," cells ",cells.size()," species ",counts.size())
		quit(0 if valid else 1)
		return
	var packed={}
	var size=0
	for key in chunks:
		var bytes=chunks[key].to_byte_array().compress(FileAccess.COMPRESSION_ZSTD)
		packed[key]=[chunks[key].size()/16,bytes]
		size+=bytes.size()
	var resource=Resource.new()
	resource.set_meta("cells",packed)
	resource.set_meta("counts",counts)
	resource.set_meta("atlas",ATLAS)
	var err=ResourceSaver.save(resource,"res://campaign/valley/forest.res")
	print("Forest placements ",total," cells ",packed.size()," bytes ",size," saved ",err)
	quit(err)
