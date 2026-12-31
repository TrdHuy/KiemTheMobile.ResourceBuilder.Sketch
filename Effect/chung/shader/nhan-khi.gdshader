shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Nhãn khí lửa: vầng khói tròn rỗng giữa, hai dải sáng trắng viền đỏ quét ngang quanh như con mắt mở dần.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 90.0, 1) = 50.0; // Vầng khói rộng
uniform float vang_khoi : hint_range(0.0, 2.0, 0.01) = 1.0; // Vầng khói
uniform float dai_quet : hint_range(0.0, 2.0, 0.01) = 1.0; // Dải quét
uniform float sai_dai : hint_range(25.0, 110.0, 1) = 70.0; // Dải rộng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.80, 0.08, 0.10); // Màu viền
uniform vec3 giua : source_color = vec3(0.95, 0.52, 0.36); // Màu khói
uniform vec3 sang : source_color = vec3(1.0, 0.96, 0.90); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV)-vec2(0.0,6.0);float r=length(p),hien=smoothstep(0.03,0.20,t),tat=1.0-smoothstep(0.84,1.0,t),n=min_hat(p/19.0+vec2(t*2.0,-t*3.0));vec4 o=vec4(0.0);
	float R=ban_kinh*mix(0.95,0.70,t),v=exp(-pow((r-R+(n-0.5)*16.0)/(ban_kinh*0.33),2.0)),ngoai=exp(-pow(r/(ban_kinh*1.45),2.0)*1.3)*(0.25+0.75*n),so=0.92+0.08*sin(r*0.42+n*3.0),kh=exp(-pow(p.x/(ban_kinh*0.42),2.0))*smoothstep(-ban_kinh*2.1,-ban_kinh*1.1,p.y)*smoothstep(4.0,-26.0,p.y)*n;
	o=vec4(giua,0.62)*clamp(v*0.86*so+ngoai*0.30*smoothstep(ban_kinh*0.25,ban_kinh*0.7,r)+kh*0.35,0.0,1.0)*0.86*hien*tat*vang_khoi;
	// dải quét: cung elip dẹt mở khép theo thời gian, gồm nhiều sợi
	float mo=cos(t*3.4+0.45);for(float j=0.0;j<2.0;j+=1.0){float k=0.0,l=0.0;for(float i=0.0;i<5.0;i+=1.0){vec2 z=bam(i*2.7+j*11.0+hat_giong);float B=ban_kinh*(j==0.0?0.62*mo:-0.55*mo)+(z.x-0.5)*20.0,A=sai_dai*(0.90+0.16*z.y),lx=(p.x-(j==0.0?-4.0:4.0)*mo)/A,yv=B*sqrt(max(1.0-lx*lx,0.0))+(j==0.0?3.0:-6.0)*(1.0-abs(mo)),e=(p.y-yv-4.0)/(0.8+2.6*(1.0-lx*lx)*z.y);float a=exp(-e*e)*step(abs(lx),1.0)*(1.0-0.4*lx*lx);k+=a;l+=exp(-abs(p.y-yv-4.0)/6.0)*step(abs(lx),1.0)*0.3;}
		float s=smoothstep(0.02,0.24,t)*tat*dai_quet;o=cong(o,vec4(toi,0.6)*min(l,1.0)*0.72*s);o=cong(o,vec4(mix(mix(toi,giua,0.4),sang,smoothstep(0.25,0.95,k)),0.92)*min(k*0.8,1.0)*s);}
	// vành cầu mảnh dưới
	float c=exp(-pow((length(p-vec2(0.0,4.0))-sai_dai*0.88)/1.6,2.0))*smoothstep(-10.0,40.0,p.y);o=cong(o,vec4(mix(toi,giua,0.4),0.6)*c*0.62*hien*(1.0-smoothstep(0.55,0.85,t))*dai_quet);COLOR=cuoi(o)*COLOR.a;
}
