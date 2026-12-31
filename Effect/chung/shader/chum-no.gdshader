shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Nhiều chùm nổ mềm nối nhau, mỗi chùm tỏa tia lửa li ti như bồ công anh, kèm khói mỏng và sét vụn.

group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 120.0, 1) = 54.0; // Bán kính vùng nổ
uniform float so_chum : hint_range(1.0, 6.0, 1) = 3.0; // Số chùm nổ
uniform float co_chum : hint_range(0.2, 1.2, 0.01) = 0.78; // Cỡ mỗi chùm
uniform float noi_nhau : hint_range(0.0, 0.8, 0.01) = 0.3; // Độ nối nhau
uniform float tia_li_ti : hint_range(0.0, 2.0, 0.01) = 1.0; // Tia li ti
uniform float khoi_mong : hint_range(0.0, 2.0, 0.01) = 1.0; // Khói mỏng
uniform float hat_lua : hint_range(0.0, 2.0, 0.01) = 1.0; // Hạt lửa
uniform float set_vun : hint_range(0.0, 2.0, 0.01) = 1.0; // Sét vụn
uniform float loi_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Lõi sáng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.72, 0.36, 0.14); // Màu đậm
uniform vec3 giua : source_color = vec3(1.0, 0.70, 0.34); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.95, 0.74); // Màu sáng
group_uniforms;

void fragment(){
	vec2 p=diem(UV);float R=ban_kinh;vec4 o=vec4(0.0),tr=vec4(0.0);float hat=0.0;
	for(float i=0.0;i<6.0;i+=1.0){if(i>=so_chum)break;
		// chùm đầu bên trái, chùm hai lệch xuống, các chùm sau sang phải rồi vòng lại
		vec2 z=bam(i*7.7+hat_giong+3.0);float g=2.96-i*(so_chum>3.5?PI2/so_chum:1.55)-(i>1.5?0.55:0.0),bd=i/max(so_chum,1.0)*noi_nhau*1.2,s=clamp((t-bd)/(1.0-noi_nhau*0.78),0.0,1.0);if(s<=0.0)continue;
		vec2 c=vec2(cos(g)*0.66,sin(g)*0.42)*R*(so_chum<1.5?0.0:1.0),d=p-c;float co_=R*co_chum*(1.0-0.10*i+0.10*z.x),no=ra(s/0.45),r=length(d),gd=atan(d.y,d.x),sg=s<0.999?1.0-muot(0.55,1.0,s):0.0;
		// khói mỏng xám ấm, mép xơ mềm
		float n=texture(nhieu,d*0.0125+vec2(i*0.37,-s*0.12)).r*0.65+texture(nhieu,d*0.031+vec2(0.2,i*0.21)).r*0.35,kr=(r/(co_*(0.55+0.62*no))+(n-0.5)*1.1),k=(1.0-smoothstep(0.35,1.05,kr))*(0.35+0.75*n)*khoi_mong*muot(0.05,0.25,s)*(1.0-muot(0.60,1.0,s))*0.62;
		o=tren(vec4(mix(vec3(0.62,0.58,0.52),sang,0.35)*k,k*0.8),o);
		// quầng và lõi
		float q=exp(-r*r/(co_*co_*(0.06+0.22*no)*(0.55+0.9*n)))*(1.0-0.45*muot(0.15,0.45,s))*(1.0-muot(0.50,0.98,s))*loi_sang;q=min(q,1.0);tr=tren(quang(min(q*1.10,1.0),mix(toi,giua,0.55),mix(giua,sang,0.45),mix(sang,vec3(1.0),0.45),0.78),tr);
		// tia li ti: nhiều nan mảnh dài ngắn khác nhau, đứt quãng về phía ngoài
		for(float j=0.0;j<2.0;j+=1.0){float N=j<0.5?46.0:29.0,oo=mod(floor((gd/PI2+0.5)*N),N);vec2 z2=bam(oo*3.1+i*17.0+j*61.0);float gg=((oo+0.3+0.4*z2.x)/N-0.5)*PI2;vec2 u=vec2(cos(gg),sin(gg));float x=dot(d,u),y=dot(d,vec2(-u.y,u.x)),den=co_*(0.45+0.65*z2.y)*no,tu=den*0.95*muot(0.15,0.95,s),e=exp(-y*y/(0.35+0.25*j))*smoothstep(tu-4.0,tu+3.0,x)*(1.0-smoothstep(den*0.55,den,x))*(0.45+0.55*texture(nhieu,vec2(x*0.035-s*0.6,oo*0.13)).r*1.6)*step(2.0,x);
			e=min(e*tia_li_ti,1.0)*sg*0.72;tr=tren(vec4(mix(giua,mix(sang,vec3(1.0),0.5),0.45+0.55*z2.x)*e,e*0.72),tr);}
		for(float j=0.0;j<20.0;j+=1.0){vec2 z2=bam(j*2.7+i*31.0+hat_giong),z3=bam(j*4.9+i*13.0+5.0);float gg=z2.x*PI2,xa=co_*(0.25+1.0*z2.y)*ra(s/0.8);vec2 e=d-vec2(cos(gg),sin(gg))*xa-vec2(0.0,7.0*s*s);float nh=0.35+0.65*pow(0.5+0.5*sin(PI2*(s*2.5+z3.x)),2.0);hat+=(exp(-dot(e,e)/(0.7+1.3*z3.y))+0.30*exp(-dot(e,e)/14.0))*nh*muot(0.05,0.20,s)*(1.0-muot(0.55+0.35*z3.x,1.0,s));}}
	o=tren(tr,o);
	hat=min(hat*hat_lua,1.0);o=cong(o,vec4(mix(giua,vec3(1.0,0.98,0.90),0.35+0.6*hat)*hat,hat*0.85));
	// sét vụn: vài nét cong ngắn lúc mới nổ
	if(set_vun>0.0){float d=99.0,pha=floor(t*12.0);for(float i=0.0;i<7.0;i+=1.0){vec2 z=bam(i*3.9+pha*2.3+hat_giong),z2=bam(i*2.1+pha*5.1+7.0);float gg=z.x*PI2;vec2 c=vec2(cos(gg)*0.9+0.1,sin(gg)*0.62)*R*(0.35+0.55*z.y),v=vec2(cos(gg+1.2+z2.x),sin(gg+1.2+z2.x))*(9.0+13.0*z2.y);d=min(d,tia_set_d(p,c,c+v,i+pha*3.0,6.0));}
		float e=((1.0-smoothstep(0.3,1.2,d))+0.25*exp(-d*0.35))*min(set_vun,1.0)*(1.0-muot(0.30,0.62,t));o=tren(vec4(mix(giua,sang,0.6)*e,e*0.85),o);}
	COLOR=cuoi(net_chung(o*muot(-0.05,0.05,t)*(1.0-muot(0.88,1.0,t)),1.0,1.0,0.0))*COLOR.a;
}
