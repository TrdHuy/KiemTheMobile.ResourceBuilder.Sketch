shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Khói cuộn: "Đạn bay" cho cụm khói bay theo hướng và lặp, tắt đi là khói nổ bung rồi tan.

group_uniforms Hinh;
uniform float ban_kinh : hint_range(15.0, 110.0, 1) = 46.0; // Bán kính
uniform float dan_bay : hint_range(0.0, 1.0, 1) = 0.0; // Đạn bay
uniform float cuon : hint_range(0.0, 30.0, 0.5) = 12.0; // Độ cuộn
uniform float khoi_day : hint_range(0.0, 2.0, 0.01) = 1.0; // Khói dày
uniform float loi_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Lõi sáng
uniform float chop : hint_range(0.0, 2.0, 0.01) = 1.0; // Chớp hình sao
uniform float giot : hint_range(0.0, 2.0, 0.01) = 1.0; // Giọt văng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.04, 0.26, 0.05); // Màu đậm
uniform vec3 giua : source_color = vec3(0.20, 0.66, 0.16); // Màu chính
uniform vec3 sang : source_color = vec3(0.78, 1.0, 0.52); // Màu sáng
group_uniforms;

float khoi(vec2 p,vec2 d){return texture(nhieu,p*0.0078+d).r*0.62+texture(nhieu,p*0.0156+d*2.0+0.3).r*0.38;}
void fragment(){
	vec2 p=diem(UV);float R=ban_kinh;vec4 o=vec4(0.0);
	vec2 u=vec2(cos(huong),sin(huong)),q=vec2(dot(p,u),dot(p,vec2(-u.y,u.x)));
	if(dan_bay>0.5){
		// nhiễu trôi trọn một vòng ảnh nên nối liền khi lặp
		float a=khoi(q,vec2(t,0.1)),b=khoi(q+31.0,vec2(t,0.6));vec2 k=q+vec2(a-0.5,b-0.5)*cuon*2.0;
		float x=k.x/R,be=mix(0.16,0.52,smoothstep(-1.5,0.35,x))*sqrt(max(0.0,1.0-pow(max(x-0.25,0.0)/0.62,2.0))),e=(1.0-smoothstep(be*0.25,max(be,0.02),abs(k.y)/R))*smoothstep(-1.55,-0.5,x)*step(x,0.88);
		o=lop(clamp(e*(0.42+0.95*a),0.0,1.0)*khoi_day*0.95,toi,giua,sang,0.78);
		float l=exp(-dot(k-vec2(R*0.30,0.0),k-vec2(R*0.30,0.0))/(R*R*0.075))*loi_sang;o=tren(vec4(mix(giua,sang,0.85)*l,l*0.72)*min(1.0,0.7+0.3*b),o);
	}else{
		float no=ra(t/0.5),a=khoi(p,vec2(hat_giong,t*0.35)),b=khoi(p+47.0,vec2(0.2,t*0.30));vec2 k=p+vec2(a-0.5,b-0.5)*cuon*3.0*(0.5+t);float r=length(k),Rn=R*(0.30+0.66*no);
		float e=(1.0-smoothstep(Rn*0.45,Rn,r))*(0.50+0.85*a),ho=smoothstep(muot(0.35,1.0,t)*1.05-0.22,muot(0.35,1.0,t)*1.05,b+0.10);
		float nong=1.0-muot(0.15,0.65,t);o=lop(clamp(e*(0.62+0.45*nong)*khoi_day,0.0,1.0),toi,giua,sang,0.86)*ho;
		float l=exp(-r*r/(Rn*Rn*0.30))*nong*loi_sang;l=min(l,1.0);o=tren(vec4(mix(giua,sang,0.8)*l,l*0.75),o);
		if(giot>0.0){float s=0.0;for(float i=0.0;i<24.0;i+=1.0){vec2 z=bam(i*3.1+hat_giong*5.0),z2=bam(i*2.3+9.0);float gg=z.x*PI2;s+=1.0-smoothstep(0.8,1.6,length(p-vec2(cos(gg),sin(gg))*R*(0.45+0.52*z.y)*no)/(1.0+1.4*z2.x));}
			s=min(s*giot,1.0)*muot(0.08,0.2,t)*(1.0-muot(0.45,0.85,t));o=tren(vec4(mix(giua,sang,0.6)*s,s*0.9),o);}
		vec2 e2=abs(p);float ch=(exp(-dot(e2,e2)/(R*R*0.018))+exp(-e2.x*0.55-e2.y*0.09)+exp(-e2.y*0.55-e2.x*0.09))*chop*(1.0-muot(0.08,0.32,t));ch=min(ch,1.0);o=tren(vec4(mix(sang,vec3(1.0),0.8)*ch,ch*0.92),o);
		o*=1.0-muot(0.84,1.0,t);
	}
	COLOR=cuoi(o)*COLOR.a;
}
