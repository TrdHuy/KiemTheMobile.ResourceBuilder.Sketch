shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Thánh hỏa lệnh khung trứng viền lửa xoay một vòng, lõi bừng sáng, bốc lửa rồi vỡ thành tàn lửa và sao.
uniform sampler2D vat : filter_linear, repeat_disable;

group_uniforms Hinh;
uniform float cao_lenh : hint_range(40.0, 200.0, 1) = 116.0; // Lệnh cao
uniform float luc_no : hint_range(0.3, 0.8, 0.01) = 0.52; // Lúc bừng
uniform float hao_quang : hint_range(0.0, 2.0, 0.01) = 1.0; // Hào quang
uniform float lua_boc : hint_range(0.0, 2.0, 0.01) = 1.0; // Lửa bốc
uniform float sao : hint_range(0.0, 2.0, 0.01) = 1.0; // Sao văng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.20, 0.52, 0.01); // Màu đậm
uniform vec3 giua : source_color = vec3(0.50, 0.94, 0.03); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 1.0, 0.40); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

// vật thể cỡ `co_` điểm ảnh đặt giữa gốc q; trả màu theo khối và viền sáng
vec4 ve_vat(vec2 q,vec2 co_){
	vec2 w=q/co_+0.5;if(w.x<0.0||w.x>1.0||w.y<0.0||w.y>1.0)return vec4(0.0);
	vec4 k=texture(vat,w);float d=(k.g-0.5)*48.0*co_.y/float(textureSize(vat,0).y),a=smoothstep(-0.6,0.7,d),ria=(1.0-smoothstep(0.3,2.0,d))*a;
	vec3 c=mix(mix(toi,giua,smoothstep(0.05,0.55,k.r)),sang,smoothstep(0.60,1.0,k.r)*0.75+ria*0.35);return vec4(c*a,a);
}

void fragment(){
	vec2 p=diem(UV);vec4 o=vec4(0.0);float x=t/luc_no,g=min(x,1.0)*6.2832*0.5+0.42*(1.0-min(x,1.0)),c=cos(g+0.35*(1.0-smoothstep(0.7,1.0,x))),k=clamp((t-luc_no)/(1.0-luc_no),0.0,1.0);c=(c<0.0?-1.0:1.0)*max(abs(c),0.09);
	vec2 ts=vec2(textureSize(vat,0)),co_=vec2(cao_lenh*ts.x/ts.y,cao_lenh),q=vec2(p.x/c,p.y-p.x*0.28*sin(g)*sign(c)*abs(c));float r=length(p);
	o=vec4(giua,0.5)*exp(-pow(length(p/vec2(0.8,1.0))/(cao_lenh*0.44),2.0))*0.20*hao_quang*(1.0-smoothstep(0.55,1.0,k));
	vec4 v=ve_vat(q,co_);vec2 w=q/co_+0.5;float d=0.0;if(w.x>0.0&&w.x<1.0&&w.y>0.0&&w.y<1.0)d=(texture(vat,w).g-0.5)*48.0*cao_lenh/ts.y;else d=-24.0;o=cong(o,vec4(giua,0.7)*exp(-max(-d,0.0)/2.6)*smoothstep(-8.6,-5.0,d)*(1.0-v.a)*0.62*(1.0-smoothstep(0.10,0.55,k)));
	// thân lệnh tan theo nhiễu khi bốc lửa
	float n=may(p/7.0),con=1.0-smoothstep(n-0.10,n+0.06,k*1.5)*step(0.001,k);o=tren(v*mix(1.0,0.0,1.0-con)*0.97,o);o=cong(o,vec4(toi,0.55)*(1.0-smoothstep(0.80,0.96,length(p/vec2(0.29,0.38)+vec2(0.0,3.0))/cao_lenh))*0.35*con*(1.0-v.a));
	// lửa bốc: các mảng xé rách bay lên
	float tl=smoothstep(luc_no-0.10,luc_no+0.06,t),y=p.y+k*18.0,m=1.0-smoothstep(0.55,1.0,length(vec2(p.x/(cao_lenh*0.42*(1.0-0.30*smoothstep(0.0,-cao_lenh*0.5,y))),(y+6.0)/(cao_lenh*0.62)))+(0.5-n)*0.5),n2=min_hat(vec2(p.x/4.2,p.y/6.0+t*16.0)),rac=mix(0.42,0.80,k);
	float f=m*smoothstep(rac,rac+0.10,n2+0.12*m);o=tren(vec4(mix(mix(toi,giua,smoothstep(rac,rac+0.16,n2)),sang,smoothstep(rac+0.12,rac+0.26,n2+0.10*m)*(1.0-k*0.6)),0.94)*f*tl*(1.0-smoothstep(0.80,1.0,k))*lua_boc,o);
	float b=smoothstep(luc_no-0.18,luc_no-0.04,t)*(1.0-smoothstep(0.10,0.62,k)),e=(r-cao_lenh*(0.12+0.22*k))/1.8;o=cong(o,vec4(sang,0.95)*exp(-r*r/(cao_lenh*1.5))*b);o=cong(o,vec4(mix(giua,sang,0.6),0.8)*exp(-e*e)*0.78*step(0.001,k)*(1.0-smoothstep(0.35,0.65,k)));
	float s=0.0;for(float i=0.0;i<26.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong),z2=bam(i*4.7+2.0);float ag=i*2.39996;vec2 u=p-vec2(cos(ag),sin(ag)*1.05)*cao_lenh*(0.22+0.62*ra(k*1.1)*(0.55+0.55*z.y)),a=abs(u);s+=(dom(u,1.1+0.8*z2.x)+0.6*(exp(-a.x*1.0-a.y*0.32)+exp(-a.y*1.0-a.x*0.32)))*smoothstep(0.0,0.12,k)*(1.0-smoothstep(0.50+0.3*z2.y,0.68+0.3*z2.y,k));}
	o=cong(o,vec4(mix(sang,vec3(1.0),0.4),0.92)*min(s,1.0)*sao);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
