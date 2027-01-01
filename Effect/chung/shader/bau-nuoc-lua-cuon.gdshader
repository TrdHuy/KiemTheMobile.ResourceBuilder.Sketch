shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Bầu nước pha lê dâng lên quanh người: đáy sủi bọt trắng, ngoài là đài tia lam tím xòe như cánh hoa, hai dải lụa sáng cuốn quanh bầu
// bay vút lên với ngôi sao ở đầu dải, hai dòng bụi sao lượn vòng bên ngoài; cuối cùng bầu vỡ thành bụi sao. Lặp được.
group_uniforms Hinh;
uniform float rong_bau : hint_range(20.0, 60.0, 1) = 35.0; // Bầu rộng
uniform float cao_bau : hint_range(50.0, 150.0, 1) = 92.0; // Bầu cao
uniform float vach_bau : hint_range(0.0, 2.0, 0.01) = 1.0; // Vách bầu
uniform float bot_trang : hint_range(0.0, 2.0, 0.01) = 1.0; // Bọt trắng đáy bầu
uniform float dai_tia : hint_range(0.0, 2.0, 0.01) = 1.0; // Đài tia lam tím
uniform float dai_lua : hint_range(0.0, 2.0, 0.01) = 1.0; // Dải lụa cuốn
uniform float cuon_nhanh : hint_range(0.3, 2.0, 0.01) = 1.0; // Dải lụa cuốn nhanh
uniform float bui_sao : hint_range(0.0, 2.0, 0.01) = 1.0; // Bụi sao
uniform float anh_sao : hint_range(0.0, 2.0, 0.01) = 1.0; // Ngôi sao đầu dải

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.06, 0.13, 0.80); // Màu đậm
uniform vec3 giua : source_color = vec3(0.05, 0.62, 1.0); // Màu chính
uniform vec3 sang : source_color = vec3(0.86, 0.99, 1.0); // Màu sáng
uniform vec3 mau_tia : source_color = vec3(0.27, 0.25, 1.0); // Màu đài tia
group_uniforms;

float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}
float sao4(vec2 c,float co,float dai_){vec2 b=abs(c);return min(exp(-dot(c,c)/(co*co))+0.8*exp(-b.x/0.75-b.y/dai_)+0.8*exp(-b.y/0.75-b.x/dai_),1.0);}
// chỗ trên dải lụa: s từ 0 (đầu) tới 1 (đuôi)
vec2 lua_(float s,float gh,float yh,float doc,float R){float g=gh-s*8.2;return vec2(cos(g)*R*(1.0-0.10*s),yh+doc*s+sin(g)*R*0.30);}
// x: thân dải, y: quầng, z: lõi sáng; tr = 1 là nửa trước, 0 là nửa khuất sau bầu
vec3 dai_cuon(vec2 p,float gh,float yh,float doc,float R,float day_,float tr){
	float th=0.0,qu=0.0,loi=0.0;vec2 a=lua_(0.0,gh,yh,doc,R);
	for(float i=1.0;i<=40.0;i+=1.0){float s=i/40.0;vec2 b=lua_(s,gh,yh,doc,R);float mat=sin(gh-(s-0.0125)*8.2);if((mat>0.0)==(tr>0.5)){
		vec2 v=b-a,u=p-a;float k=clamp(dot(u,v)/max(dot(v,v),0.01),0.0,1.0);vec2 e=u-v*k;float w=day_*(0.18+1.0*pow(sin(pow(s,0.6)*3.1416),1.5)*(0.45+0.55*abs(mat)))*(1.0-s*0.45),l=length(e*vec2(1.0,0.72)),mo=(1.0-smoothstep(0.55,1.0,s));
		th=max(th,(1.0-smoothstep(w*0.55,w+0.7,l))*mo);qu=max(qu,exp(-l/(w*0.8+2.6))*mo);loi=max(loi,(1.0-smoothstep(0.0,w*0.55+0.5,abs(e.y+w*0.35)+abs(e.x)*0.4))*mo*(1.0-s*0.7));}a=b;}
	return vec3(th,qu,loi);
}
void fragment(){
	vec2 p=diem(UV)-vec2(0.0,76.0);float no=mix(0.44,1.0,ra(t/0.30)),cao=cao_bau*mix(0.10,1.0,smoothstep(0.0,0.46,t)),vo=smoothstep(0.70,0.94,t),con=1.0-vo,hien=mix(0.55,1.0,smoothstep(0.0,0.16,t));vec4 o=vec4(0.0);
	float W0=rong_bau*no;
	// đài tia: sợi lam tím xòe từ đáy, hai bên dài, phía dưới ngắn
	vec2 c=p-vec2(0.0,-13.0*no);float a=atan(c.y,c.x),r=length(c),hs=abs(cos(a)),tr_=max(-sin(a),0.0),du=max(sin(a),0.0),L=W0*(1.42+0.66*hs+0.25*tr_*hs-0.30*du)*(1.0+0.05*sin(t*PI2*2.0));
	float soi=min_hat(vec2(a*8.0+60.0,r/26.0-t*3.0))*0.62+min_hat(vec2(a*26.0+90.0,r/18.0-t*4.0))*0.38,mt=(1.0-smoothstep(0.50,1.02,r/L+(0.5-soi)*0.34))*smoothstep(0.35,0.80,r/W0+0.25*du);
	o=vec4(mix(mau_tia*0.75,mix(mau_tia,vec3(0.74,0.76,1.0),0.55),smoothstep(0.52,0.82,soi)*(1.0-smoothstep(0.6,1.0,r/L))),0.72)*mt*(0.72+0.55*soi)*0.95*min(dai_tia,1.3)*hien*mix(1.0,0.30,vo);
	// dải lụa phía sau bầu
	float ph=clamp(t/0.92,0.0,1.0),gh=-2.2+ph*15.0*cuon_nhanh,yh=mix(-4.0,-cao_bau*1.46,pow(ph,0.62)),R1=W0*1.06,gh2=gh+2.7,yh2=mix(0.0,-cao_bau*0.92,pow(ph,0.95)),mlu=smoothstep(0.02,0.14,t)*(1.0-smoothstep(0.80,0.95,t));
	float d1=mix(14.0,66.0,ph),d2=mix(10.0,54.0,ph);
	vec3 s1=dai_cuon(p,gh,yh,d1,R1,3.6,0.0),s2=dai_cuon(p,gh2,yh2,d2,R1*0.92,5.4,0.0);float qs=max(s1.y,s2.y),ts=max(s1.x,s2.x);
	o=cong(o,vec4(mix(toi,giua,0.45),0.6)*qs*0.62*mlu*dai_lua);o=tren(net_chung(vec4(mix(toi,giua,0.72),0.85)*ts*0.80*mlu*min(dai_lua,1.2),1.0,1.0,1.0),o);
	// bầu nước: vách trong, rìa sáng, sóng ngang xoay
	float yy=clamp(-p.y/max(cao,1.0),0.0,1.0),W=W0*(0.80+0.30*sin(pow(yy,0.62)*3.1416)-0.04*yy),x=p.x/W,ben=sqrt(max(1.0-x*x,0.0)),day_=W0*0.34*ben,mieng=W*0.26;
	float trong_=(1.0-smoothstep(0.985,1.03,abs(x)))*(1.0-smoothstep(day_-1.0,day_+1.0,p.y)),dinh=smoothstep(-mieng*ben-1.5,-mieng*ben+2.5,p.y+cao),bau=trong_*dinh;float ria=pow(clamp(abs(x),0.0,1.0),4.0),gx=asin(clamp(x,-1.0,1.0));
	float song=may(vec2(gx*1.6-t*7.0,(p.y-day_*0.9)/6.5+t*3.0)),n=may(p/9.0+vec2(t*2.0,t*5.0)),vb=con*hien*vach_bau;
	o=tren(vec4(mix(toi*0.9,giua,0.20+0.55*ria+0.35*smoothstep(0.55,0.75,song)),0.80)*bau*(0.28+0.44*ria+0.34*smoothstep(0.52,0.74,song)*(1.0-0.5*yy))*min(vb,1.3),o);
	o=cong(o,vec4(mix(giua,sang,0.35),0.85)*exp(-pow((abs(x)-0.965)*W/1.25,2.0))*bau*0.72*vb*(1.0-0.75*yy)*(0.45+0.9*may(vec2(p.y/8.0+t*6.0,sign(x)*3.0))));
	float tg=(length((p+vec2(0.0,cao))/vec2(1.0,0.26))-W0*0.80)*0.62;o=cong(o,vec4(mix(giua,sang,0.15),0.8)*(exp(-tg*tg/1.6)*0.50+0.30*exp(-abs(tg)/4.0))*smoothstep(-0.2,0.9,sin(atan((p.y+cao)*3.8,p.x)-t*14.0))*vb);
	// luồng sáng ngọc quét ngang thân bầu, chìm dần xuống đáy
	float lq=(p.y-day_*0.8+cao*0.34*(1.0+0.35*sin(t*9.0)))/(9.0*no);o=cong(o,vec4(mix(giua,vec3(0.10,0.95,1.0),0.6),0.75)*exp(-lq*lq)*bau*smoothstep(0.10,0.28,t)*(0.35+0.75*n)*0.80*vb);
	// bọt trắng: dày ở đáy và hai bên hông, lòng bầu chừa chỗ tối
	float by=p.y-day_*0.75,vd=exp(-pow(by/(8.5*no),2.0)),vh=smoothstep(0.45,0.98,abs(x))*smoothstep(-cao*0.66,-cao*0.22,p.y),mb=clamp(vd*(0.55+0.45*ben)+vh,0.0,1.0)*smoothstep(1.10,0.94,abs(x)*(1.0+0.05*(n-0.5)))*(1.0-smoothstep(day_+1.0,day_+4.5,p.y)),bt=min_hat(p/4.6+vec2(3.0,t*5.0))*0.58+min_hat(p/2.1+vec2(9.0,t*8.0))*0.42,bb=smoothstep(0.46,0.72,bt*0.95+mb*0.22)*smoothstep(0.05,0.55,mb)*smoothstep(0.14,0.30,t);
	o=cong(o,vec4(mix(giua,sang,0.25),0.7)*mb*smoothstep(0.08,0.26,t)*0.66*mix(1.0,0.10,vo)*bot_trang);o=tren(vec4(mix(mix(giua,sang,0.62),vec3(1.0),smoothstep(0.45,0.90,bb+0.25*(bt-0.5))),0.95)*bb*0.94*mix(1.0,0.10,vo)*min(bot_trang,1.1),o);
	// vòng xoáy ở đáy lúc mới trào
	float vx=0.0;for(float i=0.0;i<4.0;i+=1.0){float l=(length(p/vec2(1.0,0.50)+vec2(0.0,6.0*i*no))-W0*(0.92-0.07*i))*0.8;vx+=exp(-l*l)*(0.35+0.65*smoothstep(-0.4,0.9,sin(atan(p.y*2.0,p.x)+t*22.0+i*1.3)));}o=cong(o,vec4(mix(giua,sang,0.22),0.85)*min(vx,1.0)*0.85*(1.0-smoothstep(0.18,0.44,t))*vach_bau);
	// dải lụa phía trước
	vec3 f1=dai_cuon(p,gh,yh,d1,R1,3.6,1.0),f2=dai_cuon(p,gh2,yh2,d2,R1*0.92,5.4,1.0);float qf=max(f1.y,f2.y),tf=max(f1.x,f2.x),lf=max(f1.z,f2.z);
	o=cong(o,vec4(mix(toi,giua,0.75),0.7)*qf*0.60*mlu*dai_lua);o=tren(net_chung(vec4(mix(giua,sang,0.12+0.72*lf),0.94)*tf*0.94*mlu*min(dai_lua,1.05),1.0,1.0,1.0),o);
	// sao ở đầu dải và sao lấp lánh trên thân bầu
	vec2 h1=p-lua_(0.015,gh,yh,d1,R1),h2=p-lua_(0.015,gh2,yh2,d2,R1*0.92);float nhay=0.75+0.25*sin(t*50.0),ss=sao4(h1,3.8,9.5)+0.9*sao4(h2,3.2,7.5);
	for(float i=0.0;i<18.0;i+=1.0){vec2 z=bam(i*3.7+hat_giong+8.0),z2=bam(i*5.3+19.0);float k=fract(t*2.0+z2.x),g=z.x*PI2+t*4.0;vec2 q=p-vec2(cos(g)*W0*1.02,sin(g)*W0*0.30-cao*(0.08+0.95*z.y));ss+=sao4(q,1.1+1.1*z2.y,2.0+3.4*z2.y)*pow(sin(k*3.1416),2.0)*smoothstep(0.12,0.3,t)*(0.55+0.45*sin(g));}
	for(float i=0.0;i<16.0;i+=1.0){vec2 z=bam(i*4.1+hat_giong+40.0);float u=(i+z.x)/16.0*0.42;vec2 q=p-lua_(u,i<8.5?gh:gh2,i<8.5?yh:yh2,i<8.5?d1:d2,R1)-(z-0.5)*vec2(7.0,8.0);ss+=sao4(q,1.1+0.9*z.y,1.8+2.0*z.y)*(1.0-u*1.6);}
	o=cong(o,vec4(mix(sang,vec3(1.0),0.55),0.96)*min(ss,1.0)*mlu*nhay*min(anh_sao,1.3));
	// bụi sao: hai dòng lượn vòng bên ngoài
	float bq=0.0,bs=0.0;for(float i=0.0;i<84.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong+70.0),z2=bam(i*4.7+81.0);float don=mod(i,2.0),s=z.x,g=0.5+don*3.1416-t*6.5+s*1.9,yb=mix(-20.0,-cao_bau*1.16,clamp(t*1.25-s*0.20,0.0,1.0));vec2 q=p-vec2(cos(g)*(W0*1.72+6.0*(z.y-0.5)),yb+sin(g)*W0*0.52+10.0*(z2.x-0.5));
		float e=dot(q,q),m=1.0-smoothstep(0.6,1.0,s);bs+=exp(-e/(0.55+1.9*z2.y*z2.y))*m;bq+=exp(-e/40.0)*m;}
	float mbs=smoothstep(0.02,0.14,t)*(1.0-smoothstep(0.82,1.0,t));o=cong(o,vec4(mau_tia,0.5)*min(bq*0.30,1.0)*0.34*mbs*bui_sao);o=cong(o,vec4(mix(mau_tia,vec3(1.0),0.72),0.92)*min(bs,1.0)*mbs*bui_sao);
	// bầu vỡ thành bụi sao bốc lên
	float v2=0.0,kv=clamp((t-0.60)/0.40,0.0,1.0);for(float i=0.0;i<80.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong+130.0),z2=bam(i*5.1+141.0);float g=i*2.39996;vec2 q=p-vec2(cos(g)*W0*(0.25+0.95*z.x)*(0.8+0.5*ra(kv)),-cao_bau*(0.18+0.90*z.y)-20.0*kv*z2.x+sin(g)*W0*0.25);v2+=sao4(q,0.8+1.0*z2.y,1.0+1.6*z2.y*z2.y)*smoothstep(0.35*z2.x,0.35*z2.x+0.3,kv)*(0.55+0.45*sin(i*2.1+t*30.0));}
	o=cong(o,vec4(mix(giua,sang,0.80),0.94)*min(v2,1.0)*(1.0-0.80*smoothstep(0.84,0.95,t))*bui_sao);o=cong(o,vec4(mix(toi,giua,0.45),0.6)*exp(-dot((p+vec2(0.0,cao_bau*0.62))/vec2(36.0,40.0),(p+vec2(0.0,cao_bau*0.62))/vec2(36.0,40.0)))*(0.3+0.9*may(p/8.0))*0.55*smoothstep(0.1,0.5,kv)*(1.0-smoothstep(0.75,1.0,kv))*vach_bau);
	COLOR=cuoi(o)*COLOR.a;
}
