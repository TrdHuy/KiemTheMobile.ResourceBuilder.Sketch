shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Cổng lửa hình trứng: vành mềm hai bên, nhiều vòng mảnh xếp trong lòng, hạt lửa phun tỏa từ chân, rồi rút lên đỉnh.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(15.0, 80.0, 1) = 37.0; // Nửa bề rộng
uniform float cao : hint_range(20.0, 130.0, 1) = 72.0; // Nửa chiều cao
uniform float vong_trong : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng trong
uniform float hat_lua : hint_range(0.0, 2.0, 0.01) = 1.0; // Hạt lửa
uniform float phun_xa : hint_range(20.0, 120.0, 1) = 78.0; // Phun xa

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.82, 0.12, 0.02); // Màu đậm
uniform vec3 giua : source_color = vec3(1.0, 0.36, 0.08); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.74, 0.30); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV)+vec2(0.0,14.0);float n=min_hat(p/1.8),A=ban_kinh,B=cao,y=p.y/B;vec4 o=vec4(0.0);float hien=smoothstep(-0.25,0.10,y+1.15-2.5*(1.0-smoothstep(0.03,0.26,t)))*(1.0-smoothstep(-0.25,0.15,y-1.2+2.2*smoothstep(0.60,0.97,t)));
	float r=length(p/vec2(A,B)),e=(r-0.96)*A/(3.2+2.4*abs(p.x)/A),v=exp(-e*e)*(0.55+0.45*smoothstep(0.1,0.6,abs(p.x)/A)),tr=1.0-smoothstep(0.90,1.0,r);o=vec4(toi,0.6)*tr*0.20*hien;
	float g=0.0;for(float i=0.0;i<11.0;i+=1.0){float u=(i+0.5+t*2.0)/12.0,cy=mix(B*0.80,-B*0.88,u),w=A*0.95*sqrt(max(1.0-cy*cy/(B*B),0.0)),q=(p.y-cy+w*0.30*sqrt(max(1.0-p.x*p.x/(w*w+0.01),0.0)))/0.9;g+=exp(-q*q)*step(abs(p.x),w)*(0.45+0.55*abs(p.x)/max(w,1.0));}
	o=cong(o,vec4(mix(toi,giua,0.6),0.6)*min(g,1.0)*0.62*hien*vong_trong*(1.0-0.5*smoothstep(0.5,0.8,t)));o=tren(vec4(mix(mix(toi,giua,smoothstep(0.1,0.6,v)),sang,smoothstep(0.62,1.0,v)*0.75),0.86)*v*hien*0.92,o);
	// hạt lửa: kéo dài theo hướng bay, dày ở chân rồi tỏa rộng
	vec2 c=vec2(0.0,B*mix(0.76,0.20,smoothstep(0.20,0.62,t)));float f=0.0,f2=0.0;for(float i=0.0;i<210.0;i+=1.0){vec2 z=bam(i*2.1+hat_giong),z2=bam(i*3.7+5.0);float a=z.x*PI2,s=clamp((t-0.08-0.20*z2.x)/0.66,0.0,1.0),R=4.0+phun_xa*(0.10+0.95*z.y)*ra(s*1.3);vec2 k=vec2(cos(a),sin(a)*0.80),q=p-c-k*R;float dx=dot(q,normalize(k)),dy=dot(q,vec2(-normalize(k).y,normalize(k).x)),co=0.6+0.7*z2.y;f+=exp(-(dy*dy)/(co*co)-dx*dx/(co*co*(1.2+5.0*z2.x)))*step(0.001,s)*(1.0-smoothstep(0.62,1.0,s));}
	f=min(f,1.0)*hat_lua*(1.0-smoothstep(0.72,0.92,t));o=cong(o,vec4(mix(mix(toi,giua,0.6),sang,smoothstep(0.55,1.0,f)*0.7),0.85)*f);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
