shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Hoa sen ngọc dáng bát, lòng rỗng, nở ra trong mưa giọt sáng rồi tan thành hạt; các mảnh trắng bay vút lên, chụm lại và nổ thành chùm sao.
// Từng cánh là hình vẽ trong khuôn, uốn cong trong không gian rồi chiếu theo góc nhìn của game.
uniform sampler2D vat : filter_linear, repeat_disable;

group_uniforms Hinh;
uniform float co_sen : hint_range(30.0, 80.0, 1) = 62.0; // Cỡ hoa sen
uniform float be_canh : hint_range(0.6, 1.5, 0.01) = 1.18; // Bề ngang cánh
uniform float do_no : hint_range(0.0, 1.0, 0.01) = 0.6; // Độ nở
uniform float quay : hint_range(0.0, 600.0, 5) = 300.0; // Hoa quay nhanh
uniform float do_ro : hint_range(0.2, 1.2, 0.01) = 0.90; // Độ rõ của cánh
uniform float quang_sen : hint_range(0.0, 2.0, 0.01) = 1.0; // Quầng quanh hoa
uniform float mua_giot : hint_range(0.0, 2.0, 0.01) = 1.0; // Mưa giọt sáng
uniform float bui_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Bụi sáng
uniform float manh_bay : hint_range(0.0, 2.0, 0.01) = 1.0; // Mảnh trắng bay lên
uniform float no_dinh : hint_range(0.0, 2.0, 0.01) = 1.0; // Nổ trên đỉnh
uniform float vong_sao : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng sao cuối

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.10, 0.50, 0.44); // Màu đậm
uniform vec3 giua : source_color = vec3(0.38, 0.87, 0.75); // Màu chính
uniform vec3 sang : source_color = vec3(0.84, 1.0, 0.97); // Màu sáng
group_uniforms;

const float NGA = 0.60;          // góc nhìn xuống của game
const float SO_BUOC = 14.0;
const vec4 CANH = vec4(0.2621,0.5000,0.3311,0.8889); // chỗ của cánh trong khuôn
const vec2 TAM = vec2(0.0,74.0); // lòng hoa
const vec2 DINH = vec2(3.0,-58.0); // chỗ nổ

float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
// điểm trên sống cánh: k 0 ở gốc, 1 ở đầu; g0 g1 là góc ngẩng ở gốc và đầu. Trả về khoảng cách ra ngoài và độ cao
vec2 song(float k,float L,float g0,float g1){float d=g1-g0,g=g0+d*k;return vec2(L*0.26+L*(sin(g)-sin(g0))/d,L*(cos(g0)-cos(g))/d);}
vec2 chieu(vec2 h,float c,float s){return vec2(h.x*c,h.x*s*NGA-h.y*sqrt(1.0-NGA*NGA));}
// một cánh ở góc g quanh tâm. Giải k sao cho điểm ảnh nằm trên đường ngang của cánh
vec4 canh(vec2 p,float g,float L,float g0,float g1,float ro){
	float c=cos(g),s=sin(g),cao=sqrt(1.0-NGA*NGA);vec2 T=vec2(-s,c*NGA),N=vec2(c*NGA,s);float np=dot(N,p),tt=dot(T,T);vec4 o=vec4(0.0);
	vec2 h=song(0.0,L,g0,g1);float f0=np-(h.x*NGA-h.y*cao*s);
	for(float i=1.0;i<=SO_BUOC;i+=1.0){h=song(i/SO_BUOC,L,g0,g1);float f1=np-(h.x*NGA-h.y*cao*s);
		if(f0*f1<=0.0&&abs(f0-f1)>0.00001){float k=(i-1.0+f0/(f0-f1))/SO_BUOC;h=song(k,L,g0,g1);float v=dot(p-chieu(h,c,s),T)/tt/(L*0.5795*be_canh);
			if(abs(v)<0.56){vec4 m=texture(vat,CANH.xy+vec2(v,0.5-k)*CANH.zw);
				float d=(m.g-0.5)*48.0*L/256.0*mix(0.45,1.0,sqrt(tt)),a=smoothstep(-0.6,0.8,d),ria=(1.0-smoothstep(0.3,2.2,d))*a;
				// sáng từ phải trên, đầu cánh sáng, gốc cánh chìm vào lòng hoa
				float mat=0.5+0.5*dot(normalize(vec2(c+v*1.4*-s,s+v*1.4*c)),normalize(DEN_CHINH.xy)),e=-0.02+0.50*k+0.46*mat+0.16*m.r-0.45*abs(v)+0.18*smoothstep(0.0,0.6,s)+0.22*(min_hat(vec2(v*9.0+20.0,k*2.5))-0.5);
				vec3 mau=mix(mix(toi,giua,smoothstep(0.05,0.48,e)),sang,smoothstep(0.42,0.90,e)*0.90);
				vec4 b=vec4(mix(mau,sang,ria*(0.25+0.45*mat)),1.0)*a*min(ro*do_ro*mix(smoothstep(0.02,0.52,k),1.0,0.85*smoothstep(0.2,0.8,s)),0.97);o=tren(b,o);}}
		f0=f1;}
	return o;
}
float thon(vec2 p,vec2 a,vec2 b,float ra_,float rb){vec2 u=p-a,v=b-a;float h=clamp(dot(u,v)/max(dot(v,v),0.01),0.0,1.0);return length(u-v*h)-mix(ra_,rb,h);}
// khoảng cách tới sống cánh, dùng cho quầng mềm ôm theo hoa
float gan_canh(vec2 p,float g,float L,float g0,float g1){float c=cos(g),s=sin(g);vec2 a=chieu(song(0.15,L,g0,g1),c,s),b=chieu(song(0.55,L,g0,g1),c,s),d=chieu(song(0.92,L,g0,g1),c,s);return min(thon(p,a,b,L*0.20,L*0.24),thon(p,b,d,L*0.24,L*0.02));}
// lăng kính mảnh: mảnh cánh trắng nhọn hai đầu
float manh(vec2 u,float g,float L,float w){vec2 d=vec2(cos(g),sin(g));float x=dot(u,d)/L,y=abs(dot(u,vec2(-d.y,d.x))+x*x*w*0.6);return (1.0-smoothstep(-0.5,0.7,y-w*max(1.0-x*x,0.0)))*step(abs(x),1.0);}
float sao4(vec2 e,float co){e=abs(e)/co;return exp(-dot(e,e)*0.55)+0.8*exp(-e.x*1.7-e.y*0.30)+0.8*exp(-e.y*1.7-e.x*0.30);}
float khoang(float a,float b,float c,float d){return smoothstep(a,b,t)*(1.0-smoothstep(c,d,t));}

void fragment(){
	vec2 p=diem(UV),q=p-TAM;vec4 o=vec4(0.0);
	// hoa sen: nụ khép, bung ra, cánh cao tan trước
	float no=ra(clamp((t-0.02)/0.28,0.0,1.0)),hien=smoothstep(-0.03,0.13,t),L=co_sen*mix(0.72,1.0,no),b=PI2/6.0,pha=0.5+quay/60.0*(t-0.05),xoay_=(fract(pha+0.5)-0.5)*b,ben=xoay_>0.0?-1.0:1.0;
	float n0=mix(0.95,mix(0.85,0.10,do_no),no),n1=mix(2.05,mix(1.35,0.75,do_no),no),tan_=smoothstep(0.28,0.60,t);
	if(t<0.64){
		float gan=99.0;vec4 h=vec4(0.0);
		// vẽ từ sau ra trước
		for(float i=0.0;i<6.0;i+=1.0){float k=ceil(i*0.5)*(mod(i,2.0)<0.5?-ben:ben),g=-PI2*0.25+k*b+xoay_,tr=smoothstep(0.1,1.0,sin(g)),nga=no*0.34*tr,L1=L*(1.0-0.14*tr*no);vec2 q1=q+vec2(0.0,9.0*tr*no);h=tren(canh(q1,g,L1,n0-nga,n1-nga*1.5,1.0),h);gan=min(gan,gan_canh(q1,g,L1,n0-nga,n1-nga*1.5));
			float g2=g+b*0.20,s2=sin(g2),ng2=no*0.42*smoothstep(0.1,1.0,s2);h=tren(canh(q+vec2(0.0,5.0*no*smoothstep(0.1,1.0,s2)),g2,L*0.72,n0+0.12-ng2,n1+0.10-ng2,0.85),h);}
		float hat=min_hat(p/vec2(2.2,3.4))*0.45+min_hat(p/9.0+5.0)*0.55,cao=smoothstep(-52.0,26.0,q.y),con=smoothstep(tan_*1.5-0.5,tan_*1.5-0.15,hat*0.45+cao*0.55);
		h*=con*(1.0-0.55*tan_)*(1.0-smoothstep(0.50,0.63,t));
		o=vec4(mix(giua,sang,0.25),0.45)*exp(-pow(max(gan,0.0)/5.5,1.3))*0.46*quang_sen*hien*(1.0-0.75*smoothstep(18.0,40.0,q.y))*(1.0-smoothstep(0.24,0.46,t));
		o=tren(net_chung(h*mix(0.35,1.0,hien)*hien,1.0,1.0,1.0),o);} // nét toon và viền chỉ ăn vào cánh sen
	// mưa giọt sáng: vệt đứng mảnh, lúc đầu rơi quanh hoa, sau bị hút lên đỉnh
	float hut=smoothstep(0.34,0.66,t),f=0.0;
	for(float j=0.0;j<2.0;j+=1.0){vec2 w=vec2(p.x-mix(0.0,DINH.x,hut),p.y+(j*13.0-t*70.0)*(1.0-hut)+hut*190.0*t)/vec2(5.0+j*1.3,17.0),i=floor(w);vec2 z=vec2(o_bam(i+j*40.0),o_bam(i+j*40.0+91.0)),u=(w-i-vec2(0.25+0.5*z.x,0.3+0.4*z.y))*vec2(5.0+j*1.3,17.0);
		f+=exp(-u.x*u.x*1.9-u.y*u.y/(8.0+14.0*z.x))*step(0.48,o_bam(i+j*40.0+17.0))*(0.5+0.5*z.y);}
	vec2 tm=mix(TAM+vec2(0.0,-8.0),DINH+vec2(0.0,22.0),hut),rm=mix(vec2(74.0,50.0),vec2(15.0,38.0),hut);float lm=length((p-tm)/rm);
	o=cong(o,vec4(mix(giua,sang,0.75),0.90)*min(f,1.0)*(1.0-smoothstep(0.75,1.05,lm))*mix(smoothstep(0.15,0.75,lm),1.0,hut)*khoang(0.14,0.26,0.66,0.74)*mua_giot);
	// bụi sáng: hạt li ti hình trứng, hai bên dày, giữa thưa, trôi lên chậm
	float bu=0.0;for(float j=0.0;j<3.0;j+=1.0){vec2 w=(p+vec2(j*1.7,t*(26.0+j*16.0)))/(4.2+j*0.9),i=floor(w),z=vec2(o_bam(i+j*70.0+300.0),o_bam(i+j*70.0+411.0)),u=(w-i-0.2-0.6*z)*(4.2+j*0.9);bu+=exp(-dot(u,u)*(1.5+1.5*z.y))*step(0.50,o_bam(i+j*70.0+523.0))*(0.45+0.55*z.x);}
	float di=smoothstep(0.34,0.72,t);vec2 eb=(p-vec2(0.0,mix(46.0,22.0,di)))/vec2(mix(40.0,55.0,di),mix(40.0,68.0,di));float lb=length(eb);
	o=cong(o,vec4(mix(giua,sang,0.35),0.85)*min(bu,1.0)*(1.0-smoothstep(0.35,1.0,lb+(min_hat(p/11.0)-0.5)*0.55))*(0.35+0.65*smoothstep(0.05,0.42,abs(eb.x)))*khoang(0.30,0.44,0.62,0.86)*bui_sang);
	// gân cánh sót lại: các nhánh mảnh xòe từ đáy hoa
	float ga=0.0;for(float i=0.0;i<8.0;i+=1.0){float g=(i-3.5)*0.26,z=bam(i*3.1+2.0).x;vec2 a=q-vec2((i-3.5)*4.0,26.0-abs(i-3.5)*1.2),d=vec2(sin(g),-cos(g));float x=dot(a,d),y=dot(a,vec2(-d.y,d.x))-(min_hat(vec2(x/16.0,i*9.0))-0.5)*7.0;ga+=exp(-y*y*2.2)*smoothstep(0.0,6.0,x)*(1.0-smoothstep(26.0+20.0*z,40.0+22.0*z,x))*smoothstep(0.30,0.75,min_hat(vec2(x/1.8,i*5.0)));}
	o=cong(o,vec4(giua,0.7)*min(ga,1.0)*0.62*khoang(0.34,0.46,0.52,0.66)*bui_sang);
	// mảnh cánh trắng: rời hoa, bay lên, chụm lại thành bó rồi đâm vào đỉnh
	float len=clamp((t-0.30)/0.42,0.0,1.0),ms=0.0,mq=0.0;for(float i=0.0;i<9.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong),z2=bam(i*5.3+7.0);float u=clamp(len*1.15-z.y*0.15,0.0,1.0),bo=smoothstep(0.35,0.95,u);vec2 c=vec2(mix((z.x-0.5)*56.0,(z.x-0.5)*13.0,bo)+DINH.x*bo,mix(TAM.y-8.0+z.y*22.0,DINH.y+12.0+z2.y*20.0,u*u*(3.0-2.0*u)));
		float g=mix((z2.x-0.5)*1.5+1.57,1.57+(z.x-0.5)*0.35,bo),l=mix(8.0,15.0,z2.y)*mix(1.0,1.25,bo);ms=max(ms,manh(p-c,g,l,mix(1.1,1.8,z2.x)));mq+=exp(-dot(p-c,p-c)/90.0);}
	float km=khoang(0.32,0.44,0.70,0.78);o=cong(o,vec4(giua,0.5)*min(mq,1.2)*0.26*km*manh_bay);o=tren(vec4(mix(sang,vec3(1.0),0.6),0.95)*ms*km*min(manh_bay,1.0),o);
	// khói ngọc mỏng trùm đầu bó
	vec2 k0=(p-vec2(DINH.x,mix(30.0,DINH.y+4.0,len)))/vec2(13.0,20.0);o=cong(o,vec4(mix(toi,giua,0.7),0.6)*(1.0-smoothstep(0.2,1.0,length(k0)+(0.5-min_hat(p/vec2(2.5,8.0)+vec2(0.0,t*20.0)))*1.1))*khoang(0.48,0.60,0.72,0.82)*0.85*manh_bay);
	// nổ: tia dồn thành từng chùm dài ngắn khác nhau, lõi trắng, sương ngọc
	vec2 c=p-DINH;float r=length(c),a=atan(c.y,c.x)/PI2+0.5,bn=ra(clamp((t-0.68)/0.16,0.0,1.0)),chum=pow(min_hat(vec2(a*9.0,3.0))*0.52+0.55*exp(-pow((a-0.25)/0.05,2.0))+0.62*exp(-pow((a-0.505)/0.032,2.0)),1.6);
	float tia=0.0;for(float j=0.0;j<2.0;j+=1.0){float sl=j<0.5?52.0:83.0,x=a*sl,i=floor(x),z=o_bam(vec2(i,31.0+j*9.0)),D=(20.0+72.0*chum*(0.35+0.65*z))*bn;tia+=(1.0-smoothstep(0.05,0.50,abs(x-i-0.5)))*smoothstep(1.5,9.0,r*PI2/sl*3.0)*pow(max(1.0-r/max(D,1.0),0.0),0.8)*(0.5+0.5*z)*smoothstep(1.0,6.0,r);}
	float kn=khoang(0.68,0.80,0.87,0.97)*no_dinh;o=cong(o,vec4(mix(giua,toi,0.3),0.5)*exp(-r*r/620.0)*(0.35+0.8*min_hat(p/5.0+t*6.0))*0.62*khoang(0.66,0.78,0.90,1.02)*no_dinh);
	o=cong(o,vec4(mix(sang,vec3(1.0),0.4),0.92)*min(tia*2.3+exp(-r*r/38.0)*1.1+exp(-r/9.0)*0.35,1.0)*kn);
	// vòng hoa mảnh và chùm sao nở ra
	float R=mix(14.0,39.0,ra(clamp((t-0.68)/0.26,0.0,1.0))),v=0.0;for(float i=0.0;i<5.0;i+=1.0){vec2 u=xoay(i*0.628+t*0.8)*c;float l=(length(u/vec2(1.0,0.52))-R)*mix(0.52,1.0,smoothstep(0.0,R,abs(u.x)));v+=exp(-l*l/1.5);}
	o=cong(o,vec4(vec3(0.72,0.84,0.82),0.6)*min(v,1.2)*(0.35+0.9*min_hat(c/7.0))*0.22*khoang(0.70,0.80,0.93,1.06)*vong_sao);
	float w1=0.0,w2=0.0;for(float i=0.0;i<15.0;i+=1.0){vec2 z=bam(i*3.3+8.0),z2=bam(i*6.1+1.0);float g=i*2.39996;vec2 e=c-vec2(cos(g),sin(g))*R*(0.72+0.55*z.x);float lo=0.6+0.4*sin((t*3.0+z2.x)*PI2);w1+=sao4(e,0.8+0.45*z.y)*lo;w2+=exp(-dot(e,e)/14.0);}
	float ks=khoang(0.69,0.78,0.95,1.06)*vong_sao;o=cong(o,vec4(giua*vec3(0.5,1.0,0.8),0.5)*min(w2,1.0)*0.55*ks*(1.0-smoothstep(0.86,0.96,t)));o=cong(o,vec4(mix(sang,vec3(1.0),0.5),0.95)*min(w1,1.0)*ks);
	COLOR=cuoi(o)*COLOR.a;
}
