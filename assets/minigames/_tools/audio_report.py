import sys; sys.path.insert(0,'/workspace/servicedesk-minigame-art/_tools')
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy.io import wavfile
from scipy import signal
FONT=ImageFont.truetype('/usr/share/fonts/truetype/sand-box/google/Nunito/Nunito-VariableFont_wght.ttf',13)
def cmap(v):  # 0..1 -> navy->teal->amber->white
    stops=[(0,(18,24,32)),(.35,(36,74,98)),(.6,(61,186,156)),(.85,(232,168,56)),(1,(255,250,230))]
    out=np.zeros(v.shape+(3,))
    for (a,ca),(b,cb) in zip(stops[:-1],stops[1:]):
        m=(v>=a)&(v<=b); t=((v-a)/(b-a))[...,None]
        out=np.where(m[...,None],np.array(ca)*(1-t)+np.array(cb)*t,out)
    return out.astype(np.uint8)
def panel(path,w=300,hw=70,hs=90):
    sr,x=wavfile.read(path); x=x.astype(float)/32768
    if x.ndim>1: x=x[:,0]
    img=Image.new('RGB',(w,hw+hs+18),(22,30,40)); d=ImageDraw.Draw(img)
    name=path.split('/')[-1][:-4]; dur=len(x)/sr
    d.text((4,1),f'{name}  {dur:.2f}s  pk {20*np.log10(np.abs(x).max()):.1f}dB',font=FONT,fill=(230,237,242))
    # waveform
    cols=np.array_split(x,w); mid=18+hw//2
    for i,c in enumerate(cols):
        a=c.max(); b=c.min(); d.line([(i,mid-a*hw/2),(i,mid-b*hw/2)],fill=(61,186,156))
    d.line([(0,mid),(w,mid)],fill=(60,80,100))
    f,t,S=signal.spectrogram(x,sr,nperseg=1024,noverlap=768)
    S=10*np.log10(S+1e-12); S=np.clip((S+110)/70,0,1)
    keep=f<=16000; S=S[keep][::-1]
    im=Image.fromarray(cmap(S)).resize((w,hs),Image.BILINEAR); img.paste(im,(0,18+hw))
    return img
def plot(names,folder,out,cols=4):
    ps=[panel(f'{folder}/{n}.wav') for n in names]
    pw,ph=ps[0].size; rows=(len(ps)+cols-1)//cols
    sheet=Image.new('RGB',(cols*(pw+6),rows*(ph+6)),(14,20,28))
    for i,p in enumerate(ps): sheet.paste(p,((i%cols)*(pw+6),(i//cols)*(ph+6)))
    sheet.save(out)
if __name__=='__main__':
    D='/workspace/servicedesk-minigame-art/autoslicer/audio/wav'
    plot(['whoosh_1','whoosh_4','slice_soft_1','slice_crunch_1','slice_juicy_1','slice_melon_1','splash_2','combo_03','combo_big','upgrade_purchase','relief_tick','bed_calm_loop'],D,'/tmp/audio_rep.png')
