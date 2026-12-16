from PIL import Image, ImageEnhance
import numpy as np, os
src='/home/hatch/workspace/user/files/399618_22_msif.png'
out='/home/hatch/workspace/godot/ilha-de-aurora/materiais/texturas/rocha_minerio_atlas.png'
im=Image.open(src).convert('RGB')
# Amostras nomeadas da folha (JPEG apesar de .png), recorte interno sem rotulos.
boxes={
 # Limites medidos das amostras: y 846..1049. Recorte
 # interno de 8 px evita moldura branca e rotulos.
 'pedra':(848,854,1034,1041), # primeira amostra, mais segmentada
 'cristal':(1322,854,1508,1041),
 'veio':(1549,854,1735,1041),
 # musgo: canto verde da amostra-cena, nao a ceninha inteira
 'musgo':(1775,854,1862,941),
}
cells=[]
for name,box in boxes.items():
    # Pixel maior e legivel: reduz e amplia sem suavizar tudo.
    c=im.crop(box).resize((128,128),Image.LANCZOS).resize((256,256),Image.NEAREST)
    if name=='cristal':
        # Roxo suavizado: menos saturacao, leve clareamento.
        c=ImageEnhance.Color(c).enhance(0.72)
        c=ImageEnhance.Brightness(c).enhance(1.04)
        c=ImageEnhance.Contrast(c).enhance(0.94)
    if name=='pedra':
        c=ImageEnhance.Brightness(c).enhance(1.10)
        c=ImageEnhance.Contrast(c).enhance(1.16)
    if name=='veio':
        c=ImageEnhance.Contrast(c).enhance(1.10)
    # Crossfade simetrico a partir da copia original; a
    # versao sequencial criava fantasmas e faixas claras.
    orig=np.asarray(c).astype(np.float32)
    a=orig.copy()
    w=18
    for i in range(w):
        t=0.5*((w-i)/w)**2
        a[:,i]=orig[:,i]*(1-t)+orig[:,-1-i]*t
        a[:,-1-i]=orig[:,-1-i]*(1-t)+orig[:,i]*t
    orig=a.copy()
    for i in range(w):
        t=0.5*((w-i)/w)**2
        a[i,:]=orig[i,:]*(1-t)+orig[-1-i,:]*t
        a[-1-i,:]=orig[-1-i,:]*(1-t)+orig[i,:]*t
    cells.append(Image.fromarray(np.clip(a,0,255).astype(np.uint8)))
atlas=Image.new('RGB',(512,512))
for i,c in enumerate(cells):
    atlas.paste(c,((i%2)*256,(i//2)*256))
atlas.save(out)
print(out, atlas.size, os.path.getsize(out))
