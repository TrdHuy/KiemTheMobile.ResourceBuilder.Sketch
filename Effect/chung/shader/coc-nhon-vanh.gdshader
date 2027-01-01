shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Hàng cọc nhọn đâm từ đất lên quanh vành, ngả ra ngoài, gốc cam ngọn vàng lục, đất lục sẫm loang dưới chân rồi cọc mờ dần.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(10.0, 60.0, 1) = 28.0; // Vành rộng
uniform float dai_coc : hint_range(15.0, 90.0, 1) = 48.0; // Cọc dài
uniform float so_coc : hint_range(6.0, 22.0, 1) = 12.0; // Số cọc
uniform float coc : hint_range(0.0, 2.0, 0.01) = 1.0; // Cọc nhọn
uniform float dat_loang : hint_range(0.0, 2.0, 0.01) = 1.0; // Đất loang

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.02, 0.20, 0.03); // Màu đậm
uniform vec3 giua : source_color = vec3(0.66, 0.36, 0.02); // Màu chính
uniform vec3 sang : source_color = vec3(0.88, 0.96, 0.14); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV)-vec2(0.0,16.0),d=p/vec2(1.0,0.72);float r=length(d),moc=ra(t/0.30),tat=1.0-smoothstep(0.62,0.98,t),phai=smoothstep(0.58,0.80,t);vec4 o=vec4(0.0);
	o=vec4(toi,0.88)*exp(-pow(r/(ban_kinh*1.35),4.0))*0.80*smoothstep(0.05,0.28,t)*tat*dat_loang;o=cong(o,vec4(toi*1.8,0.5)*(1.0-smoothstep(0.92,1.0,r/(ban_kinh*1.92)))*0.15*smoothstep(0.24,0.40,t)*tat*dat_loang);
	float re=may(p/vec2(5.0,3.2)+40.0);o=tren(vec4(toi*0.5,0.8)*exp(-pow(abs(re-0.5)/0.05,1.5))*(1.0-smoothstep(0.8,1.1,r/(ban_kinh*1.35)))*0.72*(1.0-smoothstep(0.10,0.40,t))*dat_loang,o);
	// cọc vẽ từ sau ra trước theo góc
	for(float i=0.0;i<22.0;i+=1.0){if(i>=so_coc)break;float k=floor((i+1.0)*0.5)*(mod(i,2.0)<1.0?1.0:-1.0),g=-1.5708+k*PI2/so_coc;vec2 z=bam(i*3.3+hat_giong),z2=bam(i*5.7+3.0);g+=(z.x-0.5)*0.46;vec2 c=vec2(cos(g),sin(g)*0.62)*ban_kinh*(0.62+0.56*z2.x);float sau=smoothstep(0.7,-0.8,sin(g)),L=dai_coc*(0.22+0.44*z.y+0.62*sau*(0.45+0.55*z2.y))*moc*smoothstep(0.0,0.06,t-0.05*z.x+0.04),W=3.9*(0.62+0.5*z.y);vec2 u=normalize(vec2(cos(g)*0.95+(z2.x-0.5)*0.8,mix(0.10,-1.15,sau)-0.20)),q=p-c;float x=dot(q,u)/max(L,1.0),y=dot(q,vec2(-u.y,u.x)),w=W*(1.0-x)*min(1.0,L/14.0);if(x<-0.12||x>1.0)continue;
		float a=(1.0-smoothstep(w-0.6,w+0.4,abs(y)))*smoothstep(-0.12,-0.04,x);float kh=smoothstep(-0.9,0.7,y/max(w,0.3)*(cos(g)>0.0?-1.0:1.0)),hn=min_hat(q/1.8+i*7.0);vec3 mc=mix(mix(giua*0.75,vec3(0.94,0.52,0.05),kh+0.35*(hn-0.5)),mix(vec3(0.58,0.70,0.04),sang,kh),smoothstep(0.08,0.42,x+0.18*(hn-0.5)));mc=mix(mc,vec3(0.20,0.46,0.08),phai*0.85);o=tren(vec4(mc,0.97)*a*coc,o);o=cong(o,vec4(sang,0.6)*exp(-pow((abs(y)-w)/0.7,2.0))*step(0.1,x)*0.24*(1.0-phai)*coc);}
	COLOR=cuoi(net_chung(o*tat*smoothstep(-0.05,0.03,t),1.0,1.0,1.0))*COLOR.a;
}
