shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Khí độc bung trên mặt đất: đám khí mềm, gai sáng tủa lên, vành tua quanh gốc, vòng khí bay lên, nấm khói và rễ sáng trong đất. Gốc tọa độ là tâm mặt đất.

group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 130.0, 1) = 62.0; // Bán kính
uniform float nghieng : hint_range(0.3, 1.0, 0.01) = 0.55; // Độ nghiêng mặt đất
uniform float dam_khi : hint_range(0.0, 2.0, 0.01) = 1.0; // Đám khí
uniform float gai : hint_range(0.0, 1.5, 0.01) = 1.0; // Gai sáng
uniform float so_gai : hint_range(4.0, 15.0, 1) = 9.0; // Số gai
uniform float dai_gai : hint_range(20.0, 180.0, 1) = 110.0; // Độ dài gai
uniform float vong_dat : hint_range(0.0, 1.5, 0.01) = 0.8; // Vòng trên đất
uniform float vanh_tua : hint_range(0.0, 2.0, 0.01) = 0.0; // Vành tua
uniform float re_dat : hint_range(0.0, 1.5, 0.01) = 0.0; // Rễ sáng trong đất
uniform float vong_len : hint_range(0.0, 1.5, 0.01) = 0.0; // Vòng khí bay lên
uniform float cao_len : hint_range(20.0, 180.0, 1) = 90.0; // Tầm bay lên
uniform float nam_khoi : hint_range(0.0, 1.5, 0.01) = 0.0; // Nấm khói
uniform float xoan : hint_range(0.0, 1.5, 0.01) = 0.0; // Dải xoắn bốc lên
uniform float tia_troi : hint_range(0.0, 1.5, 0.01) = 0.0; // Tia từ trên rọi xuống
uniform float sao : hint_range(0.0, 2.0, 0.01) = 1.0; // Sao lấp lánh
uniform float giu_cuoi : hint_range(0.0, 1.0, 0.01) = 0.0; // Giữ khung cuối

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.10, 0.34, 0.02); // Màu đậm
uniform vec3 giua : source_color = vec3(0.52, 0.86, 0.08); // Màu chính
uniform vec3 sang : source_color = vec3(0.98, 1.0, 0.72); // Màu sáng
group_uniforms;

// đám khí mềm gồm chín cụm, trả về độ đặc và độ sáng
vec2 dam(vec2 p,float R,float det,float k){vec2 nh=vec2(texture(nhieu,p*0.0085+vec2(k,t*0.20)).r,texture(nhieu,p*0.0085+vec2(0.43,k-t*0.20)).r)-0.5;float a=0.0,s=0.0;
	for(float i=0.0;i<9.0;i+=1.0){vec2 z=bam(i*7.3+k*13.0);float g=i*2.39996+k*3.0,co_=R*(0.40+0.22*z.x);vec2 d=(p-vec2(cos(g),sin(g)*det)*sqrt((i+0.5)/9.0)*R*0.72+nh*co_*1.1)/co_;float e=exp(-dot(d,d)*1.9);a+=e*(0.6+0.5*z.y);s+=e*clamp(0.5-dot(d,vec2(-0.32,0.45)),0.0,1.0);}
	float n=texture(nhieu,p*0.020+vec2(k,t*0.4)).r;return vec2(1.0-exp(-a*(0.35+1.25*n)),clamp(s/max(a,0.25)*0.85+(n-0.5)*0.7,0.0,1.0));}
vec4 mau_khi(vec2 d,float duc){float a=d.x*duc;return vec4(mix(mix(toi,giua,smoothstep(0.08,0.52,d.y)),sang,smoothstep(0.55,1.0,d.y)*0.75)*a,a*0.90);}
void fragment(){
	vec2 p=diem(UV);float R=ban_kinh,no=ra(t/0.55),tat=1.0-(1.0-giu_cuoi)*muot(0.62,0.98,t),env=muot(0.0,0.10,t);vec2 q=p/vec2(1.0,nghieng);float r=length(q),g=atan(q.y,q.x);vec4 o=vec4(0.0);
	if(vanh_tua>0.0){float n1=texture(nhieu,vec2(g*0.4775*4.0,r*0.0020-t*0.12)).r,n2=texture(nhieu,vec2(g*0.4775*9.0+0.3,r*0.0055-t*0.40)).r,n3=texture(nhieu,q*0.014+vec2(0.0,t*0.2)).r,xa=R*(0.55+0.55*no)*(0.55+0.95*n1),k=clamp(1.0-r/xa,0.0,1.0),e=smoothstep(R*0.10,R*0.40,r)*sqrt(k)*(0.20+0.55*smoothstep(0.25,0.75,n2)+0.35*n3);o=tren(quang(min(e*vanh_tua,1.0),toi,giua,sang,0.82)*tat,o);}
	if(vong_dat>0.0){float Rv=R*mix(0.35,1.12,no),b=(r-Rv)/(R*0.07),n=texture(nhieu,vec2(g*0.4775,0.2+t*0.3)).r;o=tren(quang(exp(-b*b)*(0.45+0.7*n)*vong_dat,toi,giua,sang,0.66)*tat,o);o=tren(quang(0.42*vong_dat*(1.0-smoothstep(Rv*0.2,Rv,r)),toi,giua,sang,0.42)*tat,o);}
	if(re_dat>0.0){float d=99.0;for(float i=0.0;i<9.0;i+=1.0){vec2 z=bam(i*3.9+hat_giong+1.0);float gg=(i+0.7*z.x)/9.0*PI2;vec2 u=vec2(cos(gg),sin(gg)),b=u*R*(0.55+0.45*z.y)*ra(t/0.35);d=min(d,tia_set_d(q,vec2(0.0),b,i,15.0));d=min(d,tia_set_d(q,b*0.45,b*0.45+xoay(0.7*(z.y>0.5?1.0:-1.0))*u*R*0.32*max(ra((t-0.1)/0.35),0.02),i+11.0,10.0)+0.4);}
		o=tren(net_sang(d,0.7,toi,giua,sang,0.95)*min(re_dat,1.0)*tat*(1.0-smoothstep(R*0.85,R*1.05,r)*0.8),o);}
	if(nam_khoi>0.0){float len=cao_len*ra((t-0.10)/0.60),k=muot(0.14,0.32,t);vec2 c=p+vec2(0.0,len);float w=R*(0.16+0.10*clamp(-p.y/max(len,1.0),0.0,1.0)),nx=texture(nhieu,vec2(p.x*0.012,p.y*0.008+t)).r,than=exp(-pow((p.x+(nx-0.5)*14.0)/w,2.0))*(1.0-smoothstep(-8.0,4.0,p.y))*(1.0-smoothstep(len*0.85,len+4.0,-p.y));
		o=tren(quang(than*(0.4+0.8*nx)*nam_khoi*(1.0-muot(0.45,0.80,t)),toi,giua,sang,0.62)*k,o);o=tren(mau_khi(dam(c,R*0.62*(0.65+0.45*no),0.88,hat_giong+0.7),0.80*min(nam_khoi,1.0))*k*tat,o);
		float cm=exp(-p.x*p.x/(R*0.7))*(1.0-muot(0.10,0.24,t))*(1.0-smoothstep(0.0,R*1.7,-p.y))*step(p.y,R*0.12);o=tren(vec4(mix(giua,sang,0.8)*cm,cm*0.8),o);}
	if(tia_troi>0.0){float s=0.0;for(float i=0.0;i<8.0;i+=1.0){vec2 z=bam(i*4.7+3.0);float x=(z.x-0.5)*R*0.9,k=clamp((t-0.06-0.10*z.y)/0.50,0.0,1.0),y1=-cao_len*(1.35-1.25*k),d=length(vec2(p.x-x,max(max(p.y-y1,y1-cao_len*0.55-p.y),0.0)));s+=(exp(-d*d*0.9)+0.25*exp(-d*0.35))*sin(k*3.1416)*clamp((p.y-y1)/(cao_len*0.55)+1.0,0.0,1.0);}
		o=tren(quang(min(s*tia_troi,1.0),toi,giua,sang,0.88),o);vec2 w=(p+vec2(0.0,cao_len*0.62))/vec2(1.0,0.34);float rw=length(w),s2=fract(-atan(w.y,w.x)/PI2+t*1.5),b=(rw-R*0.62)/(1.0+3.0*s2),b2=(rw-R*0.36)/1.6;o=tren(lop(min(exp(-b*b)*(0.3+0.8*s2)+exp(-b2*b2)*0.6,1.0),toi,giua,sang,0.85)*min(tia_troi,1.0)*muot(0.08,0.20,t)*(1.0-muot(0.42,0.60,t)),o);}
	if(dam_khi>0.0)o=tren(mau_khi(dam(p+vec2(0.0,R*0.18+R*0.22*t),R*0.80*(0.45+0.55*no),0.72,hat_giong),0.92*min(dam_khi,1.2))*(1.0-(1.0-giu_cuoi*0.4)*muot(0.50,0.95,t)),o);
	if(gai>0.0){float d=0.0,bo=0.0,L=dai_gai*ra((t-0.08)/0.30);for(float i=0.0;i<15.0;i+=1.0){if(i>=so_gai)break;vec2 z=bam(i*4.3+hat_giong*3.0+2.0);float gg=-3.1416*(0.02+0.96*(i+0.85*z.x)/so_gai),l=L*(0.42+0.58*z.y)*mix(0.72,1.0,abs(sin(gg)));vec2 u=vec2(cos(gg),sin(gg));float x=dot(p,u),y=abs(dot(p,vec2(-u.y,u.x))),h=clamp(x/max(l,1.0),0.0,1.0),w=(0.5+R*0.030)*(1.0-h)*smoothstep(0.0,0.10,h),tr=step(0.0,x)*step(x,l);d=max(d,(1.0-smoothstep(w-0.6,w+0.6,y))*tr*step(0.02,w));bo=max(bo,exp(-pow(y/(w+2.6),2.0))*tr*(1.0-h));}
		o=tren(vec4(giua*bo*0.50,bo*0.30)*tat*min(gai,1.0),o);o=tren(vec4(mix(sang,vec3(1.0),0.3)*d,d*0.92)*tat*min(gai,1.0),o);}
	if(vong_len>0.0){for(float i=0.0;i<2.0;i+=1.0){float k=clamp((t-0.04-0.14*i)/0.72,0.0,1.0),y0=mix(R*0.10,-cao_len,k*k*(3.0-2.0*k)),dn=mix(0.40,1.25,k);vec2 w=(p-vec2(0.0,y0))/vec2(1.0,dn);float rw=length(w),Ri=R*mix(0.62,0.30,k)*(1.0-0.16*i),b=(rw-Ri)*min(dn,1.0)/(1.2+R*0.028);o=tren(lop(exp(-b*b)*1.1,toi,giua,mix(sang,vec3(1.0),0.4),0.92)*sin(k*3.1416)*min(vong_len,1.0),o);}}
	if(xoan>0.0){vec4 sau=vec4(0.0),tr=vec4(0.0);float len=max(cao_len*ra((t-0.04)/0.40),24.0),h=clamp((R*0.10-p.y)/max(len,1.0),0.0,1.0),w=R*(0.62-0.16*h)*mix(0.7,1.0,no);for(float i=0.0;i<5.0;i+=1.0){vec2 z=bam(i*4.7+1.0);float ph=h*(5.0+2.5*z.y)*(z.x>0.4?1.0:-1.0)+i*1.257+t*4.5,x=cos(ph)*w*(0.75+0.35*z.y),d=abs(p.x-x)/sqrt(1.0+pow(sin(ph)*w*(5.0+2.5*z.y)/max(len,1.0),2.0)),dn=smoothstep(0.0,0.12,h)*(1.0-smoothstep(0.62,1.0,h));
			vec4 v=net_sang(d,0.5+0.9*(0.5+0.5*sin(ph)),toi,mix(giua,vec3(0.45,0.90,0.95),step(2.5,i)),mix(sang,vec3(1.0),0.4),1.0)*dn*tat*muot(0.05,0.18,t)*min(xoan,1.0);if(sin(ph)>0.0)tr=tren(v,tr);else sau=tren(v*0.6,sau);}o=tren(tr,tren(sau,o));}
	if(sao>0.0){float s=0.0;for(float i=0.0;i<18.0;i+=1.0){vec2 z=bam(i*6.1+hat_giong+2.0),z2=bam(i*2.7+3.0);float gg=i*2.39996;vec2 e=abs(p-vec2(cos(gg)*0.95,sin(gg)*0.75-0.35)*R*(0.25+0.9*z.y)*(0.5+0.5*no));float nh=pow(0.5+0.5*sin(PI2*(t*1.5+z2.x)),2.0)*muot(0.10,0.25,t)*(1.0-muot(0.65,0.95,t));s+=(exp(-dot(e,e)*0.30)+0.8*exp(-e.x*1.0-e.y*0.20)+0.8*exp(-e.y*1.0-e.x*0.20))*nh*(0.4+0.7*z2.y);}
		s=min(s*sao,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.6)*s,s*0.75));}
	COLOR=cuoi(o*env)*COLOR.a;
}
