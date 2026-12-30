shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Kiếm khí bay theo hướng, một hoặc nhiều thanh, có vệt sáng kéo sau. Lặp được, dùng cho 16 hướng.
uniform sampler2D vat : filter_linear, repeat_disable;

group_uniforms Hinh;
uniform float dai_kiem : hint_range(24.0, 200.0, 1) = 90.0; // Độ dài kiếm
uniform float so_kiem : hint_range(1.0, 7.0, 1) = 1.0; // Số kiếm
uniform float gian_ngang : hint_range(4.0, 30.0, 0.5) = 13.0; // Giãn ngang
uniform float so_le : hint_range(0.0, 40.0, 1) = 18.0; // So le dọc
uniform float hao_quang : hint_range(0.0, 2.0, 0.01) = 1.0; // Hào quang
uniform float vet_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Vệt sáng kéo sau

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.08, 0.22, 0.66); // Màu đậm
uniform vec3 giua : source_color = vec3(0.20, 0.62, 0.96); // Màu chính
uniform vec3 sang : source_color = vec3(0.76, 0.95, 1.0); // Màu sáng
group_uniforms;

// khuôn kiếm nằm ngang, mũi quay sang trái; q tính theo hướng mũi: x dọc thân, y ngang
vec2 doc_kiem(vec2 q,float dai_){vec2 c=vec2(textureSize(vat,0)),u=vec2(-q.x,q.y)*(c.x*0.89/dai_)/c+0.5;if(u.x<0.0||u.y<0.0||u.x>1.0||u.y>1.0)return vec2(0.0);return texture(vat,u).rg;}
vec4 ve_kiem(vec2 q,float dai_,float them){
	vec2 h=doc_kiem(q,dai_);float w=clamp(fwidth(h.g)*0.9,0.02,0.25),a=smoothstep(0.5-w,0.5+w,h.g),bo=smoothstep(0.5-w*3.2,0.5-w*1.6,h.g)*dam()*0.75;
	vec4 o=vec4(mix(tong(0.22+0.72*h.r,toi,giua,sang),vec3(1.0),0.25*smoothstep(0.55,0.95,h.r)+them)*a,a*0.96);
	return tren(o,vec4(toi*0.55*bo,bo));
}

void fragment(){
	vec2 p=diem(UV),u=vec2(cos(huong),sin(huong)),n=vec2(-u.y,u.x); if(n.y<-0.0001)n=-n;   // mặt sáng của kiếm luôn ở phía trên
	vec2 q=vec2(dot(p,u),dot(p,n)); vec4 o=vec4(0.0); float L=dai_kiem;
	for(float i=0.0;i<7.0;i+=1.0){if(i>=so_kiem)break;
		vec2 z=bam(i*3.1+hat_giong);float giu=i-(so_kiem-1.0)*0.5;vec2 c=vec2(-abs(giu)*so_le*0.62+(z.x-0.5)*so_le*step(1.5,so_kiem)+sin(PI2*(t+z.y))*1.2*step(1.5,so_kiem),giu*gian_ngang),e=q-c;
		float x=e.x/L,doc_=smoothstep(-0.98,-0.05,x)*(1.0-smoothstep(0.40,0.56,x)),r=L*(0.055+0.035*smoothstep(-0.8,0.1,x));
		float nh=texture(nhieu,vec2(q.x*0.0052+t,e.y*0.016+z.x)).r;
		float hq=exp(-pow(e.y/r,2.0))*doc_*(0.55+0.75*nh); o=tren(quang(hq*hao_quang*0.70,toi,giua,sang,0.55),o);
		float ve=exp(-pow(e.y/(r*0.42),2.0))*smoothstep(-1.0,-0.35,x)*(1.0-smoothstep(-0.30,0.05,x))*smoothstep(0.30,0.62,nh);o=tren(lop(ve*vet_sang,toi,giua,sang,0.80),o);
	}
	for(float i=0.0;i<7.0;i+=1.0){if(i>=so_kiem)break;
		vec2 z=bam(i*3.1+hat_giong);float giu=i-(so_kiem-1.0)*0.5;vec2 c=vec2(-abs(giu)*so_le*0.62+(z.x-0.5)*so_le*step(1.5,so_kiem)+sin(PI2*(t+z.y))*1.2*step(1.5,so_kiem),giu*gian_ngang);
		float loe=exp(-pow(((q.x-c.x)/L-mix(-0.7,0.9,t))*9.0,2.0));o=tren(ve_kiem(q-c,L,loe*0.55),o);}
	COLOR=cuoi(o)*COLOR.a;
}
