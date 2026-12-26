import klayout.lay as lay,sys
view=lay.LayoutView()
view.load_layout(sys.argv[1],0)
view.max_hier()
view.set_config("background-color","#102B41")
view.set_config("grid-visible","false")
view.set_config("text-visible","false")
colors={68:0x345275,69:0x37748b,70:0x65dcca,71:0xffc288,72:0xff934c}
for layer in view.each_layer():
    layer.visible=layer.source_layer in colors and layer.source_datatype==20
    if layer.visible:
        layer.fill_color=layer.frame_color=colors[layer.source_layer]
        layer.dither_pattern=0
view.zoom_fit()
print(view.active_cellview().cell.dbbox())
view.save_image(sys.argv[2],1500,1500)
