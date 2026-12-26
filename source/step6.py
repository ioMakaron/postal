part='Tail'
# One continuous pelt. Each station connects inner and outer profile landmarks.
guide=[(0,766,646,786,687,23),(-2,732,653,766,733,41),(-7,718,641,722,771,66),(-10,703,608,666,792,88),(-13,675,578,596,758,93),(-13,640,560,561,698,83),(-11,608,551,549,644,59),(-8,585,547,560,589,32),(-7,574,546,572,550,3)]
rows=[]
for j,(x,yi,zi,yo,zo,w) in enumerate(guide):
    row=[]
    for k in range(16):
        a=2*pi*k/16
        y=(yi+yo+(yo-yi)*cos(a))/2
        z=(zi+zo+(zo-zi)*cos(a))/2
        if j==5:
            y+=13*cos(a*5)
            z+=16*cos(a*5)
        row.append((x+w*sin(a),y,z))
    rows.append(row)
loft(rows,lambda j,k:ivory if j>=5 else (rust if j<3 and k in (0,1,14,15) else fur))