shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Ngọn lửa tơ cháy trên lõi than cam, vòng khí tròn khép dần, ba đốm xanh bay vòng quanh.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(15.0, 90.0, 1) = 50.0; // Vòng khí
uniform float cao : hint_range(30.0, 170.0, 1) = 118.0; // Lửa cao
uniform float lua_to : hint_range(0.0, 2.0, 0.01) = 1.0; // Lửa tơ
uniform float loi_than : hint_range(0.0, 2.0, 0.01) = 1.0; // Lõi than
uniform float dom_bay : hint_range(0.0, 2.0, 0.01) = 1.0; // Đốm bay
uniform float vong_khi : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng khí

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.26, 0.44, 0.02); // Màu đậm
uniform vec3 giua : source_color = vec3(0.60, 0.88, 0.08); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 1.0, 0.70); // Màu sáng
uniform vec3 mau_than : source_color = vec3(0.90, 0.46, 0.04); // Màu lõi
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV)-vec2(0.0,32.0);vec4 o=vec4(0.0);float v=smoothstep(0.10,0.50,t);
	// lửa tơ: mạng gân của nhiễu trôi lên
	float y=clamp(-p.y/cao,-0.4,1.0);vec2 u=p+vec2((may(vec2(p.x,p.y)/18.0+vec2(5.0,t*5.0))-0.5)*26.0*smoothstep(-0.1,0.7,y),0.0);float W=ban_kinh*mix(0.88,0.62,max(y,0.0)),th=1.0-smoothstep(0.52,1.0,abs(u.x)/W+(0.5-may(p/13.0+vec2(0.0,t*6.0)))*0.55);th*=smoothstep(-0.36,-0.14,y)*(1.0-smoothstep(mix(0.90,0.60,v),mix(1.0,0.95,v),y));
	float n=may(u/9.0+vec2(0.0,t*7.0)),n2=min_hat(u/4.4+vec2(0.0,t*11.0)),to=exp(-pow(abs(n-0.5)/0.055,1.4))+0.65*exp(-pow(abs(n2-0.5)/0.085,1.4));o=vec4(mix(toi,giua,0.4),0.74)*th*(0.50+0.45*n)*0.82*lua_to;o=cong(o,vec4(mix(giua,sang,(1.0-smoothstep(0.0,0.55,y))*0.75),0.88)*th*min(to,1.0)*mix(0.95,0.60,max(y,0.0))*lua_to);
	// vòng khí và bầu mờ bên trong
	float r=length(p),a=atan(p.y,p.x),g=mod(a+2.6-t*2.0,PI2)/PI2,kh=smoothstep(1.0-v*1.15,1.0-v*1.15+0.10,g+0.08),e=(r-ban_kinh)/1.3;o=cong(o,vec4(mix(toi,giua,0.55),0.55)*(1.0-smoothstep(0.90,1.0,r/ban_kinh))*(0.25+0.45*pow(min(r/ban_kinh,1.0),2.0))*v*vong_khi);o=cong(o,vec4(mix(giua,sang,0.35),0.88)*(exp(-e*e)+0.25*exp(-e*e/12.0))*kh*0.95*vong_khi);
	// lõi than sần
	float l=length(p-vec2(0.0,2.0)),nt=may(p/3.4+vec2(t*3.0,0.0)),R=12.5+(nt-0.5)*3.0;o=cong(o,vec4(mau_than,0.6)*exp(-l*l/330.0)*0.72*loi_than);o=tren(vec4(mix(mau_than*0.75,vec3(1.0,0.90,0.34),smoothstep(0.38,0.66,nt+0.25*(1.0-l/R)*(0.6+0.6*sin(t*PI2)))),0.97)*(1.0-smoothstep(R-1.5,R+0.8,l))*loi_than,o);
	// ba đốm bay vòng, kéo đuôi mảnh
	for(float i=0.0;i<3.0;i+=1.0){float ag=i*2.09+1.75-t*4.6;vec2 c=vec2(cos(ag),sin(ag))*ban_kinh*mix(1.22,1.04,v),q=p-c;float k=length(q);o=cong(o,vec4(0.05,0.86,0.06,0.72)*exp(-k*k/62.0)*0.98*dom_bay);o=cong(o,vec4(0.92,1.0,0.30,0.95)*exp(-k*k/9.0)*dom_bay);}
	COLOR=cuoi(net_chung(o*smoothstep(-0.05,0.02,t),1.0,1.0,1.0))*COLOR.a;
}
