shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Mưa kim: kim ngọc từ bốn phía lao vào thành vành, đầu kim sáng ở phía trong, đuôi mờ kéo ra ngoài. Giữa chừng loạt kim vàng
// phóng thẳng vào tâm rồi chớp sáng, cánh lê trắng bị cuốn theo. Trong vành có dải sương cuộn xoay.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(25.0, 90.0, 1) = 55.0; // Vành kim rộng
uniform float det : hint_range(0.5, 1.2, 0.01) = 0.80; // Bề ngang vành
uniform float dai_kim : hint_range(0.3, 2.0, 0.01) = 1.0; // Kim dài
uniform float day_kim : hint_range(0.5, 2.5, 0.01) = 1.0; // Kim dày
uniform float nhip : hint_range(1.0, 5.0, 1) = 3.0; // Kim lao nhanh
uniform float kim_ngoc : hint_range(0.0, 2.0, 0.01) = 1.0; // Kim ngọc
uniform float kim_vang : hint_range(0.0, 2.0, 0.01) = 1.0; // Kim vàng vào tâm
uniform float canh_le : hint_range(0.0, 2.0, 0.01) = 1.0; // Cánh lê trắng
uniform float suong : hint_range(0.0, 2.0, 0.01) = 1.0; // Sương cuộn
uniform float quang_vanh : hint_range(0.0, 2.0, 0.01) = 1.0; // Quầng vành

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.07, 0.36, 0.25); // Màu đậm
uniform vec3 giua : source_color = vec3(0.17, 0.74, 0.55); // Màu kim ngọc
uniform vec3 sang : source_color = vec3(0.80, 1.0, 0.96); // Màu đầu kim
uniform vec3 mau_vang : source_color = vec3(0.90, 0.74, 0.44); // Màu kim vàng
uniform vec3 mau_suong : source_color = vec3(0.48, 0.86, 0.86); // Màu sương
group_uniforms;

float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}
// cây kim: h đầu kim, v hướng kéo đuôi, L dài; x độ đậm cả kim, y độ sáng đầu kim
vec2 kim(vec2 p,vec2 h,vec2 v,float L,float w){
	vec2 q=p-h;float x=dot(q,v)/L;if(x<-0.06||x>1.0)return vec2(0.0);
	float e=abs(dot(q,vec2(-v.y,v.x))),rong=w*(1.0-0.55*x),m=(1.0-smoothstep(rong*0.35,rong+0.62,e))*smoothstep(-0.06,0.0,x);
	return vec2(m*pow(1.0-x,1.15),m*exp(-x*L/4.6));
}
void fragment(){
	vec2 p=diem(UV),d=p/vec2(det,1.0);float r=length(d),a=atan(d.y,d.x),R=ban_kinh,y=r/R;vec4 o=vec4(0.0);vec2 ng=vec2(cos(a),sin(a));
	// quầng mờ viền gai quanh vành
	float mep=1.20+0.34*min_hat(ng*5.0+vec2(t*3.0,8.0));o=vec4(mix(toi,giua,0.25),0.5)*smoothstep(0.62,0.92,y)*(1.0-smoothstep(mep-0.34,mep,y))*0.20*(0.45+0.9*may(d/15.0+vec2(t*2.0,0.0)))*quang_vanh;
	// sương cuộn trong vành: dải mảnh bị vặn theo bán kính, tụ nhiều ở nửa dưới
	float gs=-t*2.6+1.5*y,cs=cos(gs),sn=sin(gs);vec2 s=mat2(vec2(cs,sn),vec2(-sn,cs))*d/R;vec2 bop=vec2(may(s*2.4+3.0),may(s*2.4+vec2(21.0,7.0+t*0.8)))-0.5;
	float m1=may(s*vec2(2.0,2.9)+bop*3.0+t*0.9+11.0),soi=pow(max(1.0-abs(m1-0.5)*7.5,0.0),1.3),cum=smoothstep(0.44,0.66,may(s*1.7+bop*0.9+40.0)+0.05+0.16*d.y/R),mo=1.0-smoothstep(0.66,0.96,y);
	float sg=(soi*0.95+0.30*smoothstep(0.35,0.75,m1))*cum*mo*(0.70+0.45*min_hat(p/vec2(2.6,1.1)));
	o=tren(vec4(mix(mau_suong*0.85,mix(mau_suong,vec3(1.0),0.50),soi),0.90)*min(sg*1.35,1.0)*0.85*min(suong,1.15),o);
	// kim ngọc: hai lớp ô góc, mỗi kim một nhịp, hết nhịp thì đổi chỗ
	float f=0.0,s1=0.0;for(float j=0.0;j<2.0;j+=1.0){float N=j<0.5?66.0:54.0,id0=floor((a/PI2+0.5)*N);for(float i=-6.0;i<=6.0;i+=1.0){float id=mod(id0+i+N,N);vec2 z=bam(id*2.3+j*131.0+hat_giong);float nn=t*nhip+z.x,lan=mod(floor(nn),nhip),k=fract(nn);vec2 z1=bam(id*3.7+lan*57.0+j*91.0+5.0),z2=bam(id*5.9+lan*33.0+j*17.0+2.0);
		float g=((id+0.5+(z1.x-0.5)*1.4)/N-0.5)*PI2,lc=(z1.y-0.5)*(z2.x<0.34?3.0:1.25);vec2 v=vec2(cos(g+lc),sin(g+lc)),c=vec2(cos(g)*det,sin(g))*R*(0.80+0.40*z2.y*z2.y)+v*R*0.26*(1.0-k);
		vec2 m=kim(p,c,v,R*(0.28+0.46*z2.x)*dai_kim,(0.22+0.34*z2.y)*day_kim)*smoothstep(0.0,0.14,k)*(1.0-smoothstep(0.72,1.0,k))*(0.45+0.55*z1.y+0.1);f=f+m.x*(1.0-f*0.5);s1=max(s1,m.y);}}
	vec4 kn=vec4(mix(toi*1.5,giua,smoothstep(0.05,0.55,f)),0.88)*min(f*1.25,1.0)*min(kim_ngoc,1.2);kn=cong(kn,vec4(sang,0.95)*min(s1*1.25,1.0)*kim_ngoc);
	// cánh lê trắng cuốn vào, ngay trước loạt kim vàng
	float le=0.0;for(float i=0.0;i<20.0;i+=1.0){vec2 z=bam(i*3.1+hat_giong+60.0),z2=bam(i*4.9+71.0);float k=clamp((t-0.16-0.16*z.y)/0.40,0.0,1.0),g=(i+z.x)/20.0*PI2+0.5*k;vec2 c=vec2(cos(g)*det,sin(g))*R*mix(1.22,0.42,k),v=vec2(cos(g+0.5*(z2.x-0.5)),sin(g+0.5*(z2.x-0.5))),q=p-c;float x=dot(q,v)/(4.6+2.4*z2.y),w=dot(q,vec2(-v.y,v.x))/(1.5*(1.0-0.35*x));le=max(le,(1.0-smoothstep(0.35,1.05,length(vec2(x,w))))*sin(k*3.1416));}
	o=tren(vec4(mix(mau_suong,vec3(1.0),0.55),0.80)*le*0.72*min(canh_le,1.3),o);
	// kim vàng phóng vào tâm
	float fv=0.0,sv=0.0;for(float i=0.0;i<46.0;i+=1.0){vec2 z=bam(i*3.3+hat_giong+7.0),z2=bam(i*6.1+13.0);float k=clamp((t-0.27-0.16*z.y)/0.30,0.0,1.0),g=(i+z.x*0.9)/46.0*PI2;vec2 v=vec2(cos(g)*det,sin(g));float rr=length(v);v/=rr;vec2 c=v*rr*R*(1.02*(1.0-k*k*0.96));vec2 m=kim(p,c,v,R*(0.50+0.35*z2.x)*mix(1.0,0.45,k*k)*dai_kim,(0.34+0.34*z2.y)*day_kim)*smoothstep(0.0,0.12,k)*(1.0-smoothstep(0.86,1.0,k));fv=max(fv,m.x);sv=max(sv,m.y);}
	vec4 kv=vec4(mau_vang,0.9)*fv*min(kim_vang,1.2);kv=cong(kv,vec4(mix(mau_vang,vec3(1.0),0.78),0.97)*min(sv*1.3,1.0)*kim_vang);
	o=cong(o,net_chung(cong(kn,kv),1.0,1.0,1.0)); // nét toon và viền chỉ ăn vào kim
	// chớp ở tâm khi kim tới nơi
	float ch=smoothstep(0.34,0.52,t)*(1.0-smoothstep(0.60,0.84,t)),l=length(p),tia=pow(min_hat(vec2(cos(a),sin(a))*6.0+vec2(floor(t*12.0)*7.0,3.0)),2.0);o=cong(o,vec4(mix(mau_vang,vec3(1.0),0.15),0.7)*exp(-l/(3.0+20.0*tia))*0.85*ch*kim_vang);o=cong(o,vec4(vec3(1.0,0.99,0.94),0.96)*exp(-l*l/11.0)*ch*min(kim_vang,1.2));
	COLOR=cuoi(o)*COLOR.a;
}
