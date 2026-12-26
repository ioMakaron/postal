# Color grading by region, isolated from proportions
graded={fur:'da541e',rust:'a83718',ivory:'f7cb94',peach:'d89461',coal:'251919',amber:'ed9512',leather:'573123',navy:'283043',blue:'1e2534',sole:'362326'}
for section,(mesh,palette) in meshes.items():
    palette[:]=[graded[c] for c in palette]
    if section=='Tail':
        palette.append('c64417')
        for f in mesh.faces:
            if palette[f.material_index]==graded[fur] and f.calc_center_median().z<-.12:
                f.material_index=len(palette)-1