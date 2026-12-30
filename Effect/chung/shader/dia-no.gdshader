shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Vòng nổ lan trên mặt đất: vành dày, các vành mảnh bên trong, lõi sáng, vết nứt, tia dài, bụi đất, vòm sáng và cột sáng đứng. Gốc tọa độ là tâm vành.

group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 230.0, 1) = 84.0; // Bán kính
uniform float nghieng : hint_range(0.3, 1.0, 0.01) = 0.7; // Độ nghiêng
uniform float vanh_day : hint_range(0.0, 1.5, 0.01) = 1.0; // Vành dày
uniform float vanh_manh : hint_range(0.0, 1.5, 0.01) = 0.8; // Vành mảnh bên trong
uniform float nen_trong : hint_range(0.0, 1.5, 0.01) = 0.4; // Nền trong vành
uniform float loi_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Lõi sáng
uniform float nang_loi : hint_range(0.0, 140.0, 1) = 0.0; // Nâng lõi lên
uniform float tia_sao : hint_range(0.0, 1.5, 0.01) = 0.0; // Tia quanh lõi
uniform float cot_dung : hint_range(0.0, 1.5, 0.01) = 0.0; // Cột sáng đứng
uniform float nut_dat : hint_range(0.0, 1.5, 0.01) = 0.0; // Vết nứt
uniform float tia_dai : hint_range(0.0, 1.5, 0.01) = 0.0; // Tia dài văng ra
uniform float bui_dat : hint_range(0.0, 1.5, 0.01) = 0.0; // Bụi đất
uniform float vom_sang : hint_range(0.0, 1.5, 0.01) = 0.0; // Vòm sáng
uniform float da_vang : hint_range(0.0, 1.5, 0.01) = 0.0; // Đá văng
uniform float sao : hint_range(0.0, 2.0, 0.01) = 0.5; // Sao lấp lánh
uniform float giu_cuoi : hint_range(0.0, 1.0, 0.01) = 0.0; // Giữ khung cuối

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.60, 0.28, 0.02); // Màu đậm
uniform vec3 giua : source_color = vec3(1.0, 0.76, 0.18); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.98, 0.78); // Màu sáng
group_uniforms;

uniform vec3 mau_bui : source_color = vec3(0.86, 0.80, 0.62); // Màu bụi
void fragment(){
	vec2 p=diem(UV);float no=ra(t/0.50),R=ban_kinh*(0.28+0.72*no),env=muot(0.0,0.07,t),tat=1.0-(1.0-giu_cuoi)*muot(0.52,0.96,t);vec2 q=p/vec2(1.0,nghieng);float r=length(q),g=atan(q.y,q.x);vec4 o=vec4(0.0);
	float n=texture(nhieu,vec2(g*0.4775+t*0.3,r*0.010)).r,n2=texture(nhieu,q*0.012+vec2(0.1,t*0.25)).r,n3=texture(nhieu,q*0.030+vec2(n2*0.2,t*0.3)).r;
	if(bui_dat>0.0){float xa=R*(0.70+0.50*n),b=smoothstep(R*0.25,R*0.70,r)*(1.0-smoothstep(xa*0.75,xa*1.12,r))*smoothstep(0.30,0.68,n2*0.55+n3*0.45),kt=n3*0.9+0.10*(p.x-p.y)/R+0.15;float a=b*0.62*min(bui_dat,1.3)*tat;o=vec4(mix(mau_bui*0.45,mix(mau_bui,vec3(1.0),0.35),smoothstep(0.30,0.85,kt))*a,a*0.90);}
	if(nen_trong>0.0){float e=(1.0-smoothstep(R*0.80,R*1.0,r))*(0.30+0.5*n2)*(0.55+0.45*r/R);o=tren(quang(e*nen_trong*1.2,toi,giua,sang,0.52)*tat,o);}
	if(vanh_day>0.0){float b=(r-R*0.88)/(R*0.105),e=exp(-b*b*b*b)*(0.45+0.55*n)*(0.8+0.4*smoothstep(0.35,0.7,n3));o=tren(quang(e*vanh_day,toi,giua,sang,0.86)*tat,o);o=tren(net_sang(min(abs(r-R),abs(r-R*0.77)+0.4),0.7,toi,giua,sang,0.85)*min(vanh_day,1.0)*tat,o);}
	if(vanh_manh>0.0){for(float i=0.0;i<3.0;i+=1.0){float s=0.25+0.75*pow(0.5+0.5*sin(g*(1.0+i)+t*7.0+i*2.0),1.5);o=tren(net_sang(abs(r-R*(0.62-0.17*i)),0.35+0.9*s,toi,giua,sang,0.9)*s*min(vanh_manh,1.0)*tat,o);}}
	if(nut_dat>0.0){float d=99.0;for(float i=0.0;i<9.0;i+=1.0){vec2 z=bam(i*3.9+hat_giong+1.0);float gg=(i+0.7*z.x)/9.0*PI2;vec2 u=vec2(cos(gg),sin(gg)),b=u*R*(0.60+0.36*z.y);d=min(d,tia_set_d(q,vec2(0.0),b,i,14.0));d=min(d,tia_set_d(q,b*0.45,b*0.45+xoay(0.7*(z.y>0.5?1.0:-1.0))*u*R*0.34,i+11.0,9.0)+0.4);}o=tren(net_sang(d,0.7,toi,giua,mix(sang,vec3(1.0),0.5),0.95)*min(nut_dat,1.0)*tat,o);}
	if(vom_sang>0.0){float rv=length(p/vec2(1.0,0.92)),Rv=R*0.92,x=rv/Rv,tr=(1.0-smoothstep(Rv-1.0,Rv+1.0,rv))*(1.0-smoothstep(-R*nghieng*0.12,R*nghieng*0.30,p.y)),e=0.16+0.55*x*x*x+0.30*(n2-0.5);o=tren(quang(clamp(e,0.0,1.0),toi,giua,sang,0.62)*tr*min(vom_sang,1.2)*tat,o);o=tren(net_sang(abs(rv-Rv),1.0,toi,giua,sang,0.95)*(1.0-smoothstep(-R*nghieng*0.12,R*nghieng*0.30,p.y))*min(vom_sang,1.0)*tat,o);o=tren(net_sang(abs(rv-Rv*0.72),0.5,toi,giua,sang,0.6)*(1.0-smoothstep(-R*nghieng*0.12,R*nghieng*0.20,p.y))*min(vom_sang,1.0)*tat,o);}
	if(tia_dai>0.0){float d=0.0;for(float i=0.0;i<28.0;i+=1.0){vec2 z=bam(i*3.3+hat_giong),z2=bam(i*2.1+9.0);float gg=(i+0.8*z.x)/28.0*PI2,x1=ban_kinh*(0.55+0.50*z.y)*ra(t/0.62),L=ban_kinh*(0.16+0.22*z2.x)*(1.0-0.5*t);vec2 u=vec2(cos(gg),sin(gg)*nghieng),v=normalize(u),e=p-u*x1;float x=dot(e,v),y=dot(e,vec2(-v.y,v.x)),h=clamp((x+L)/L,0.0,1.0);d+=exp(-y*y/(0.5+1.6*h*h))*h*step(-L,x)*(1.0-smoothstep(0.0,1.5,x));}
		d=min(d*tia_dai,1.0);o=tren(quang(d,toi,giua,sang,0.94)*(1.0-(1.0-giu_cuoi)*muot(0.45,0.85,t)),o);}
	vec2 c=p+vec2(0.0,nang_loi);float rc=length(c);
	if(tia_sao>0.0){float N=18.0,gc=atan(c.y,c.x),d=0.0;for(float k=-1.0;k<2.0;k+=1.0){float o_=mod(floor((gc/PI2+0.5)*N)+k+N,N);vec2 z=bam(o_*4.7+3.0);float gg=((o_+0.2+0.6*z.x)/N-0.5)*PI2,l=ban_kinh*(0.24+0.34*z.y)*no;vec2 u=vec2(cos(gg),sin(gg));float x=dot(c,u),y=abs(dot(c,vec2(-u.y,u.x))),h=clamp(x/l,0.0,1.0),w=(0.6+ban_kinh*0.018)*(1.0-h);d=max(d,exp(-y*y/(w*w+0.15))*(1.0-h*0.6)*step(0.0,x)*step(x,l));}
		o=tren(quang(min(d*tia_sao,1.0),toi,giua,mix(sang,vec3(1.0),0.4),0.92)*tat,o);}
	if(cot_dung>0.0){float L=ban_kinh*1.05*sin(3.1416*clamp((t-0.10)/0.78,0.0,1.0)),w=1.0+ban_kinh*0.050*(1.0-muot(0.35,0.75,t)),y=abs(p.y)/max(L,1.0),e=(exp(-p.x*p.x/(w*w))+0.45*exp(-abs(p.x)/(w*1.8)))*(1.0-smoothstep(0.35,1.0,y));o=tren(vec4(mix(giua,mix(sang,vec3(1.0),0.5),min(e,1.0))*min(e,1.0),min(e,1.0)*0.75)*min(cot_dung,1.0)*smoothstep(0.0,0.35,L/ban_kinh),o);}
	if(loi_sang>0.0){float Rl=ban_kinh*0.17*(0.6+0.6*no),l=exp(-rc*rc/(Rl*Rl))*1.25+0.40*exp(-rc/(Rl*1.3));l=min(l*loi_sang,1.0)*(1.0-(1.0-giu_cuoi)*muot(0.40,0.85,t));o=tren(vec4(mix(giua,mix(sang,vec3(1.0),0.6),l)*l,l*0.88),o);}
	if(da_vang>0.0){for(float i=0.0;i<14.0;i+=1.0){vec2 z=bam(i*3.7+4.0),z2=bam(i*5.3+8.0);float s=clamp((t-0.10*z2.x)/0.85,0.0,1.0),gg=i*2.39996;vec2 e=xoay(z2.y*6.0+s*6.0)*(p-vec2(cos(gg),sin(gg)*nghieng)*ban_kinh*(0.35+0.70*z.y)*ra(s)+vec2(0.0,ban_kinh*0.55*(0.4+z.x)*s*(1.0-s)*2.0));float co_=1.2+ban_kinh*0.022*(0.6+z2.x),d=max(abs(e.x)+abs(e.y)*0.5,abs(e.y))-co_,a=(1.0-smoothstep(-0.7,0.7,d))*(1.0-muot(0.65,0.95,s))*muot(0.0,0.1,s)*min(da_vang,1.0);o=tren(vec4(mix(toi*0.55,mix(toi,giua,0.6),smoothstep(-co_,co_,e.x-e.y))*a,a*0.95),o);}}
	if(sao>0.0){float s=0.0;for(float i=0.0;i<20.0;i+=1.0){vec2 z=bam(i*6.1+hat_giong+2.0),z2=bam(i*2.7+3.0);float gg=i*2.39996;vec2 e=abs(p-vec2(cos(gg),sin(gg)*nghieng)*R*(0.20+0.85*z.y));float nh=pow(0.5+0.5*sin(PI2*(t*1.5+z2.x)),2.0)*muot(0.08,0.2,t)*(1.0-muot(0.70,0.98,t));s+=(exp(-dot(e,e)*0.32)+0.8*exp(-e.x*1.0-e.y*0.20)+0.8*exp(-e.y*1.0-e.x*0.20))*nh*(0.4+0.7*z2.y);}
		s=min(s*sao,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.6)*s,s*0.75));}
	COLOR=cuoi(o*env)*COLOR.a;
}
