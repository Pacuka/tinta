import math,sys,re
R=206
SOL=[('Kobalt','9db0ff'),('Égkék','7cc4ff'),('Petrol','5fc9d4'),('Menta','8ff0cf'),('Zöld','8be08b'),('Lime','d2f25a'),('Sárga','ffe14d'),('Narancs','ffb04d'),('Korall','ffab91'),('Piros','ff7070'),('Rózsaszín','ff9fd0'),('Lila','c9a2ff'),('Fehér','ffffff'),('Szürke','a9adc0')]
GRA=[('Naplemente','ffb04d','ff5f9e'),('Óceán','5fe0e8','6a7dff'),('Aurora','8ff0a0','5fb8ff'),('Láng','ffe14d','ff5a4d'),('Cukorka','ff9fd0','9db0ff'),('Erdő','d2f25a','3fc98a'),('Neon','ff5fe0','5ff0ff'),('Arany','fff0b0','e0a030'),('Jég','ffffff','8fd0ff'),('Levendula','ffc0f0','a98bff')]
PAL=[(n,a,a) for n,a in SOL]+GRA
IX={n:i for i,(n,_,_) in enumerate(PAL)}
EL=[('ido','Idő színe','Fehér'),('datum','Dátum színe','Kobalt'),('tantargy','Tantárgy színe','Fehér'),('tanora','Tanóra íve','Kobalt'),('lepes','Lépés íve','Kobalt'),('akku','Akku íve','Sárga'),('pulzus','Pulzus íve','Sárga'),('idojaras','Időjárás színe','Sárga'),('hatterszin','Háttér színe','Kobalt')]
K=[e for e,_,_ in EL]
def t(*v): return dict(zip(K,v))
TPL=[('Naplemente',t('Naplemente','Narancs','Fehér','Naplemente','Láng','Narancs','Rózsaszín','Narancs','Naplemente')),
('Óceán',t('Jég','Égkék','Fehér','Óceán','Petrol','Menta','Óceán','Égkék','Óceán')),
('Aurora',t('Aurora','Menta','Fehér','Aurora','Zöld','Levendula','Lila','Menta','Aurora')),
('Láng',t('Láng','Sárga','Fehér','Láng','Narancs','Sárga','Piros','Sárga','Láng')),
('Cukorka',t('Cukorka','Rózsaszín','Fehér','Cukorka','Levendula','Égkék','Rózsaszín','Rózsaszín','Cukorka')),
('Erdő',t('Erdő','Lime','Fehér','Erdő','Zöld','Lime','Korall','Lime','Erdő')),
('Neon',t('Neon','Neon','Fehér','Neon','Neon','Lime','Neon','Lime','Neon')),
('Arany',t('Arany','Arany','Fehér','Arany','Arany','Arany','Arany','Arany','Arany')),
('Szivárvány',t('Fehér','Fehér','Fehér','Láng','Erdő','Óceán','Naplemente','Sárga','Lila')),
('Karácsony',t('Fehér','Arany','Fehér','Piros','Zöld','Arany','Piros','Arany','Erdő')),
('Letisztult',t('Fehér','Szürke','Fehér','Fehér','Szürke','Szürke','Szürke','Szürke','Szürke'))]
strings={}
def st(key,val): strings[key]=val; return key
def lst(i,opts): return f'<ListConfiguration id="{i}">'+''.join(f'<ListOption id="{n}">{o}</ListOption>' for n,o in enumerate(opts))+'</ListConfiguration>'
def rect(box,line,cs):
    x,y,w,h=box; a,b,c,d=line
    return f'<PartDraw x="{x}" y="{y}" width="{w}" height="{h}"><Rectangle x="0" y="0" width="{w}" height="{h}"><Fill color="#ffffffff"><LinearGradient startX="{a-x}" startY="{b-y}" endX="{c-x}" endY="{d-y}" colors="{cs}" positions="0 1"/></Fill></Rectangle></PartDraw>'
def own(e,box,line):
    # Beállított szín nem írható átmenetbe, ezért a 2. szín egy elhalványuló réteg az 1. fölött.
    x,y,w,h=box
    solid=lambda n:f'<PartDraw x="{x}" y="{y}" width="{w}" height="{h}"><Rectangle x="0" y="0" width="{w}" height="{h}"><Fill color="[CONFIGURATION.szin_{e}.{n}]"/></Rectangle></PartDraw>'
    b=f'x="0" y="0" width="{x+w}" height="{y+h}"'
    return solid(0)+f'<Group name="atmenet" {b}><Group name="szin2" {b} renderMode="SOURCE">{solid(1)}</Group><Group name="forma2" {b} renderMode="MASK">{rect(box,line,"#00ffffff #ffffffff")}</Group></Group>'
def layer(e,box,line):
    opts=[own(e,box,line)]
    for _,m in TPL:
        _,a,b=PAL[IX[m[e]]]; opts.append(rect(box,line,f'#ff{a} #ff{b}'))
    return lst('sablon',opts)
def paint(e,box,line,shape,amb=None,W=450,H=450):
    v='' if amb is None else f'<Variant mode="AMBIENT" target="alpha" value="{amb}"/>'
    return f'<Group name="elem_{e}" x="0" y="0" width="{W}" height="{H}">{v}<Group name="szin" x="0" y="0" width="{W}" height="{H}" renderMode="SOURCE">{layer(e,box,line)}</Group><Group name="forma" x="0" y="0" width="{W}" height="{H}" renderMode="MASK">{shape}</Group></Group>'
def pos(q,s=0): return round(225+R*math.sin(math.radians(q))-s/2),round(225-R*math.cos(math.radians(q))-s/2)
QB={0:(212,0,238,240),90:(212,212,238,238),180:(0,212,238,238),270:(0,0,238,240)}
def qline(q): return (*pos(q),*pos(q+84))
def arc(q,col,th,extra='',cap='ROUND',tr='',grad=''):
    return f'<Arc centerX="225" centerY="225" width="{2*R}" height="{2*R}" startAngle="{q+8}" endAngle="{q+82}"><Stroke thickness="{th}" color="{col}" cap="{cap}"{extra}>{grad}</Stroke>{tr}</Arc>'
def pd(i): return f'<PartDraw x="0" y="0" width="450" height="450">{i}</PartDraw>'
W='#ffffffff'; DIM='#48ffffff'
def arcs(q,tr): return lst('vastag',[pd(arc(q,DIM,n)+arc(q,W,n,tr=tr)) for n in (11,6,17)])
def soft(q): 
    g=f'<SweepGradient centerX="225" centerY="225" startAngle="{q+3}" endAngle="{q+87}" direction="CLOCKWISE" colors="#30ffffff #d0ffffff #30ffffff" positions="0 0.5 1"/>'
    return lst('vastag',[pd(arc(q,W,n,grad=g)) for n in (11,6,17)])
def icon(q,src):
    x,y=pos(q,22); return f'<PartImage x="{x}" y="{y}" width="22" height="22"><Image resource="{src}"/></PartImage>'
def ctext(q,f,p):
    bot=90<=q<270; a,b=(q+80,q+10) if bot else (q+10,q+80); r=181
    return f'<PartText x="0" y="0" width="450" height="450"><TextCircular centerX="225" centerY="225" width="{2*r}" height="{2*r}" startAngle="{a}" endAngle="{b}" direction="{"COUNTER_CLOCKWISE" if bot else "CLOCKWISE"}" align="CENTER" ellipsis="TRUE"><Font family="SYNC_TO_DEVICE" size="19" weight="SEMI_BOLD" color="{W}"><Template>{f}<Parameter expression="{p}"/></Template></Font></TextCircular></PartText>'
def ptext(x,y,w,h,f,ps,size,al='CENTER',wt='SEMI_BOLD'):
    return f'<PartText x="{x}" y="{y}" width="{w}" height="{h}"><Text align="{al}" ellipsis="TRUE"><Font family="SYNC_TO_DEVICE" size="{size}" weight="{wt}" color="{W}"><Template>{f}'+''.join(f'<Parameter expression="{p}"/>' for p in ps)+'</Template></Font></Text></PartText>'
FR='clamp(([COMPLICATION.RANGED_VALUE_VALUE] - [COMPLICATION.RANGED_VALUE_MIN]) / ([COMPLICATION.RANGED_VALUE_MAX] - [COMPLICATION.RANGED_VALUE_MIN]), 0, 1)'
tr=lambda q,f:f'<Transform target="endAngle" value="{q+8} + 74 * {f}"/>'
NO='[COMPLICATION.TEXT] == null || [COMPLICATION.TEXT] == "" || [COMPLICATION.TEXT] == "-" || [COMPLICATION.TEXT] == "--"'
IM='[COMPLICATION.MONOCHROMATIC_IMAGE]'
# Condition helyett átlátszóság: a Condition csak betöltéskor értékelődik ki, az adat előtt is lefuthat.
LEP=' || '.join(f'[COMPLICATION.TITLE] == "{w}"' for w in ('Lépések','Lépés','Steps'))
q_=lambda e:e.replace('&','&amp;').replace('"','&quot;')
def vis(expr,inner,W=450,H=450): return f'<Group name="lathato" x="0" y="0" width="{W}" height="{H}"><Transform target="alpha" value="{q_(expr)}"/>{inner}</Group>'
def data(inner,W=450,H=450): return vis(f'({NO}) ? 0 : 255',inner,W,H)
def edge(i,q,e,name,policy):
    def comp(kind,draw):
        ic=icon(q,IM) if e!='lepes' else vis(f'({LEP}) ? 255 : 0',icon(q,'lepes'))+vis(f'({LEP}) ? 0 : 255',icon(q,IM))
        return f'<Complication type="{kind}">{data(paint(e,QB[q],qline(q),draw+ic+ctext(q,"%s","[COMPLICATION.TEXT]"),0))}</Complication>'
    return f'''<ComplicationSlot x="0" y="0" width="450" height="450" slotId="{i}" displayName="{name}" supportedTypes="RANGED_VALUE SHORT_TEXT EMPTY" isCustomizable="TRUE">
      <DefaultProviderPolicy {policy}/>
      <BoundingArc centerX="225" centerY="225" width="450" height="450" thickness="90" startAngle="{q-6}" endAngle="{q+84}" isRoundEdge="FALSE"/>
      {comp('RANGED_VALUE',arcs(q,tr(q,FR)))}
      {comp('SHORT_TEXT',soft(q))}
    </ComplicationSlot>'''
TP='primaryProvider="hu.pacuka.tinta/app.zan1456.folio.wear.glance.TintaComplicationService" primaryProviderType="%s" defaultSystemProvider="EMPTY" defaultSystemProviderType="EMPTY"'
H='com.samsung.android.wear.shealth/com.samsung.android.wear.shealth.complications.'
WE='com.samsung.android.watch.weather/com.samsung.android.watch.weather.complication.WeatherComplicationService'
bx,by=pos(0,22)
bicon=f'<RoundRectangle x="{bx+8}" y="{by}" width="6" height="4" cornerRadiusX="1" cornerRadiusY="1"><Fill color="{W}"/></RoundRectangle><RoundRectangle x="{bx+5}" y="{by+2}" width="12" height="18" cornerRadiusX="3" cornerRadiusY="3"><Fill color="{W}"/></RoundRectangle>'
def batt(style):
    ex,cap={'dash':(' dashIntervals="5 4"','BUTT'),'solid':('','ROUND'),'big':(' dashIntervals="24 5"','BUTT')}[style]
    return lst('vastag',[pd(arc(0,DIM,n,ex,cap)+arc(0,W,n,ex,cap,tr(0,'[BATTERY_PERCENT] / 100'))) for n in (11,6,17)])
def clock(wt): return f'<DigitalClock x="0" y="126" width="450" height="130"><TimeText x="-14" y="0" width="450" height="130" format="hh:mm" hourFormat="SYNC_TO_DEVICE" align="CENTER"><Font family="SYNC_TO_DEVICE" size="116" weight="{wt}" color="{W}"/></TimeText></DigitalClock>'
sec=f'<DigitalClock x="0" y="126" width="450" height="130"><TimeText x="368" y="73" width="50" height="40" format="ss" align="START"><Variant mode="AMBIENT" target="alpha" value="0"/><Font family="SYNC_TO_DEVICE" size="26" weight="SEMI_BOLD" color="{W}"/></TimeText></DigitalClock>'
bgm=lambda g:pd(f'<Ellipse x="0" y="0" width="450" height="450"><Fill color="{W}">{g}</Fill></Ellipse>')
full=(0,0,450,450)
def conf(i,label,default,opts):
    return f'    <ListConfiguration id="{i}" displayName="{st("cfg_"+i,label)}" screenReaderText="cfg_{i}" defaultValue="{default}">\n'+'\n'.join(f'      <ListOption id="{n}" displayName="{st(f"opt_{i}_{n}",o)}"/>' for n,o in enumerate(opts))+'\n    </ListConfiguration>'
def colconf(e,label,dn):
    return f'    <ColorConfiguration id="szin_{e}" displayName="{st("color_"+e,label)}" screenReaderText="color_{e}" defaultValue="{IX[dn]}">\n'+'\n'.join(f'      <ColorOption id="{i}" displayName="{st(f"pal_{i}",n)}" colors="#ff{a} #ff{b}"/>' for i,(n,a,b) in enumerate(PAL))+'\n    </ColorConfiguration>'
out=f'''<?xml version="1.0" encoding="UTF-8"?>
<!-- Tinta-számlap (Watch Face Format). Középen az idő és a tanóra, a szélén négy ív:
     fent akku, jobbra a tanóra haladása, lent pulzus, balra lépések (az ikon mindig az ív elején van).
     A 0. és az 1. hely adata a Tinta óra-appból jön, a többit a rendszer adja, és cserélhető.
     Amihez nincs adat, az nem jelenik meg. A ComplicationSlotok sorrendjét kiadás után nem szabad átrendezni:
     az óra frissítéskor sorrend szerint tartja meg a beállított adatokat.
     Színezés: minden elem egy színréteg (SOURCE) és egy fehér forma (MASK). A színréteg a sablonból jön,
     a 0. sablonnál az elem saját színéből. Így az ikon, a szám és az ív mindig egyforma, és lehet átmenetes. -->
<WatchFace width="450" height="450">
  <Metadata key="CLOCK_TYPE" value="DIGITAL"/>
  <Metadata key="PREVIEW_TIME" value="10:08:32"/>
  <UserConfigurations>
{conf('sablon','Sablon',0,['Saját színek']+[n for n,_ in TPL])}
{chr(10).join(colconf(*e) for e in EL)}
{conf('hatter','Háttér',0,['Fekete','Fény középről','Átmenet alulról','Átmenet felülről'])}
{conf('vastag','Ívek vastagsága',0,['Normál','Vékony','Vastag'])}
{conf('akkuiv','Akku mintája',0,['Szaggatott','Sima','Szeletes'])}
{conf('betu','Idő betűje',0,['Félkövér','Vékony','Normál','Vastag'])}
    <BooleanConfiguration id="mp" displayName="{st('cfg_mp','Másodperc')}" screenReaderText="cfg_mp" defaultValue="TRUE"/>
  </UserConfigurations>
  <Scene backgroundColor="#ff000000">

    <!-- Háttér -->
    <ListConfiguration id="hatter">
      <ListOption id="0"/>
      <ListOption id="1">{paint('hatterszin',full,(60,60,390,390),bgm('<RadialGradient centerX="225" centerY="225" radius="205" colors="#58ffffff #38ffffff #00ffffff" positions="0 0.45 1"/>'),0)}</ListOption>
      <ListOption id="2">{paint('hatterszin',full,(0,225,450,225),bgm('<LinearGradient startX="225" startY="450" endX="225" endY="110" colors="#60ffffff #00ffffff" positions="0 1"/>'),0)}</ListOption>
      <ListOption id="3">{paint('hatterszin',full,(0,225,450,225),bgm('<LinearGradient startX="225" startY="0" endX="225" endY="340" colors="#60ffffff #00ffffff" positions="0 1"/>'),0)}</ListOption>
    </ListConfiguration>

    <!-- Akku -->
    {paint('akku',QB[0],qline(0),lst('akkuiv',[batt('dash'),batt('solid'),batt('big')])+pd(bicon)+ctext(0,'%s%%','[BATTERY_PERCENT]'),0)}

    <!-- A tanóra ívének alapja: szünetben is látszik -->
    {paint('tanora',QB[90],qline(90),lst('vastag',[pd(arc(90,DIM,n)) for n in (11,6,17)])+icon(90,'ora'),60)}

    <!-- Dátum és idő -->
    {paint('datum',(75,92,300,34),(130,109,320,109),ptext(75,92,300,34,'%s %s., %s',['[MONTH_S]','[DAY]','[DAY_OF_WEEK_F]'],26))}
    {paint('ido',(40,126,345,130),(70,191,360,191),lst('betu',[clock(w) for w in ('SEMI_BOLD','LIGHT','NORMAL','BLACK')]))}
    <BooleanConfiguration id="mp">
      <BooleanOption id="TRUE">{paint('datum',(360,190,65,60),(368,215,405,215),sec,0)}</BooleanOption>
      <BooleanOption id="FALSE"/>
    </BooleanConfiguration>

    <!-- Tanóra: haladás és hátralévő idő -->
    <ComplicationSlot x="0" y="0" width="450" height="450" slotId="0" displayName="{st('ring_label','Tinta-kör')}" supportedTypes="RANGED_VALUE EMPTY" isCustomizable="TRUE">
      <DefaultProviderPolicy {TP%'RANGED_VALUE'}/>
      <BoundingBox x="125" y="205" width="325" height="245"/>
      <Complication type="RANGED_VALUE">
        {paint('tanora',QB[90],qline(90),lst('vastag',[pd(arc(90,W,n,tr=tr(90,FR))) for n in (11,6,17)]),150)}
        {paint('tanora',(125,312,200,38),(175,331,290,331),ptext(125,312,200,38,'még %s',['[COMPLICATION.TEXT]'],28))}
      </Complication>
    </ComplicationSlot>

    <!-- Tantárgy · terem -->
    <ComplicationSlot x="60" y="264" width="330" height="48" slotId="1" displayName="{st('lesson_label','Tantárgy')}" supportedTypes="LONG_TEXT SHORT_TEXT EMPTY" isCustomizable="TRUE">
      <DefaultProviderPolicy {TP%'LONG_TEXT'}/>
      <BoundingBox x="0" y="0" width="330" height="48"/>
      {''.join(f'<Complication type="{k}">'+paint('tantargy',(0,0,330,48),(30,24,300,24),ptext(0,0,330,46,'%s',['[COMPLICATION.TEXT]'],33,wt='BOLD'),W=330,H=48)+'</Complication>' for k in ('LONG_TEXT','SHORT_TEXT'))}
    </ComplicationSlot>

    <!-- Balra: lépések -->
    {edge(3,270,'lepes',st('data_left','Bal oldali adat'),f'primaryProvider="{H}steps.StepsComplicationProviderService" primaryProviderType="RANGED_VALUE" defaultSystemProvider="STEP_COUNT" defaultSystemProviderType="SHORT_TEXT"')}

    <!-- Lent: pulzus -->
    {edge(4,180,'pulzus',st('data_bottom','Alsó adat'),f'primaryProvider="{H}heartrate.HeartrateComplicationProviderService" primaryProviderType="SHORT_TEXT" defaultSystemProvider="EMPTY" defaultSystemProviderType="EMPTY"')}

    <!-- Az idő fölött: időjárás -->
    <ComplicationSlot x="172" y="52" width="106" height="34" slotId="5" displayName="{st('data_top','Felső adat')}" supportedTypes="SHORT_TEXT RANGED_VALUE EMPTY" isCustomizable="TRUE">
      <DefaultProviderPolicy primaryProvider="{WE}" primaryProviderType="SHORT_TEXT" defaultSystemProvider="EMPTY" defaultSystemProviderType="EMPTY"/>
      <BoundingBox x="0" y="0" width="106" height="34"/>
      {''.join(f'<Complication type="{k}">'+data(paint('idojaras',(0,0,106,34),(12,17,95,17),f'<PartImage x="16" y="4" width="26" height="26"><Image resource="{IM}"/></PartImage>'+ptext(46,2,60,30,'%s',['[COMPLICATION.TEXT]'],22,'START'),0,106,34),106,34)+'</Complication>' for k in ('SHORT_TEXT','RANGED_VALUE'))}
    </ComplicationSlot>
  </Scene>
</WatchFace>
'''
open(sys.argv[1],'w').write(out)
open(sys.argv[2],'w').write('<?xml version="1.0" encoding="utf-8"?>\n<resources>\n    <string name="watch_face_name">Tinta</string>\n'+''.join(f'    <string name="{k}">{v}</string>\n' for k,v in strings.items())+'</resources>\n')
