shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Mũi tên chụm: năm mũi lao từ dưới lên một điểm, chớp trắng nhiều kim, đĩa khí loang, thân tên vỡ thành mảnh lá.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(30.0, 110.0, 1) = 82.0; // Mũi đứng xa
uniform float so_mui : hint_range(3.0, 9.0, 1) = 5.0; // Số mũi
uniform float xoe : hint_range(0.4, 3.0, 0.01) = 1.86; // Góc xòe
uniform float dai_mui : hint_range(15.0, 80.0, 1) = 54.0; // Mũi dài
uniform float chop : hint_range(0.0, 2.0, 0.01) = 1.0; // Chớp trắng
uniform float kim : hint_range(0.0, 2.0, 0.01) = 1.0; // Kim sáng
uniform float dia_khi : hint_range(0.0, 2.0, 0.01) = 1.0; // Đĩa khí

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.62, 0.62, 0.04); // Màu đậm
uniform vec3 giua : source_color = vec3(0.96, 0.95, 0.10); // Màu mũi
uniform vec3 sang : source_color = vec3(1.0, 1.0, 0.82); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV)+vec2(0.0,24.0);float r=length(p),a=atan(p.y,p.x);vec4 o=vec4(0.0);
	// đĩa khí nở
	float s=clamp((t-0.24)/0.62,0.0,1.0),R=ban_kinh*(0.38+0.36*ra(s)),d=length(p/vec2(1.0,0.86));o=vec4(mix(toi,vec3(0.72,0.72,0.52),0.5),0.65)*(1.0-smoothstep(0.94,1.0,d/R))*(0.42+0.35*smoothstep(0.66,0.72,d/R))*0.40*smoothstep(0.0,0.08,s)*(1.0-smoothstep(0.55,0.95,s))*dia_khi;
	// mũi tên
	float vao=ra((t-0.04)/0.22),vo=smoothstep(0.46,0.86,t),n=min_hat(p/2.6),n2=min_hat(p/4.2+60.0);
	for(float i=0.0;i<so_mui;i+=1.0){float g=PI2*0.25+(i/(so_mui-1.0)-0.5)*xoe;vec2 u=vec2(cos(g),sin(g));float tre=smoothstep(0.02+0.03*mod(i*2.0,so_mui),0.10+0.03*mod(i*2.0,so_mui),t);vec2 q=vec2(dot(p,u),dot(p,vec2(-u.y,u.x)));float dau=ban_kinh*0.36+ban_kinh*0.40*(1.0-vao),x=(q.x-dau)/dai_mui,y=abs(q.y)/dai_mui;
		float w=x<0.24?x*0.44:mix(0.052,0.105,smoothstep(0.42,0.62,x))*(1.0-smoothstep(0.62,1.0,x)*0.92);w=max(w,x>0.13&&x<0.26?(x-0.02)*0.40:0.0);w+=vo*0.055*step(0.0,x)*(1.0-x*0.5);
		float b=(1.0-smoothstep(-0.012,0.016,y-w))*step(0.0,x)*step(x,1.0),v=mix(1.0,smoothstep(0.30+0.32*vo,0.40+0.32*vo,n*0.6+n2*0.4+0.08),smoothstep(0.0,0.12,vo));b*=v*tre*(1.0-smoothstep(0.80,0.99,t));
		o=cong(o,vec4(giua,0.4)*exp(-max(y-w,0.0)*dai_mui*0.30)*smoothstep(-0.08,0.06,x)*(1.0-smoothstep(0.94,1.08,x))*0.42*tre*(1.0-smoothstep(0.50,0.78,t)));o=tren(vec4(mix(mix(toi,giua,mix(1.0,smoothstep(0.35,0.65,n2),vo)),sang,(1.0-smoothstep(0.0,w+0.002,y))*0.72*(1.0-vo)),0.95)*b,o);}
	// kim sáng tỏa quanh, dài ngắn không đều
	float k=0.0;for(float i=0.0;i<15.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong);float g=(i+z.x*0.8)/15.0*PI2;vec2 u=vec2(cos(g),sin(g));float L=ban_kinh*(0.45+0.68*z.y*z.y)*ra((t-0.24)/0.16),b=L*smoothstep(0.44,0.96,t)*0.72,x=dot(p,u),h=clamp((x-b)/max(L-b,1.0),0.0,1.0);k=max(k,(1.0-smoothstep(0.0,1.4*sin(h*3.1416)+0.18,abs(dot(p,vec2(-u.y,u.x)))))*step(b,x)*step(x,L));}
	k*=smoothstep(0.24,0.30,t)*(1.0-smoothstep(0.78,0.97,t))*kim;o=tren(vec4(mix(giua,sang,0.6),0.9)*k*0.92,o);
	float sg=texture(nhieu,vec2(a*1.11408,0.31)).r*texture(nhieu,vec2(a*1.75070,0.67)).r*2.2,c=min(exp(-r/(4.5+15.0*sg*sg))*2.4,1.0)*(1.0-smoothstep(24.0,40.0,r))*smoothstep(0.24,0.29,t)*(1.0-smoothstep(0.36,0.48,t));o=cong(o,vec4(mix(sang,vec3(1.0),0.6),0.95)*c*chop);
	float vn=exp(-pow((r-13.0-9.0*s)/3.2,2.0))*smoothstep(0.38,0.62,texture(nhieu,vec2(a*0.95493,0.5)).r)*smoothstep(0.38,0.44,t)*(1.0-smoothstep(0.52,0.66,t));o=cong(o,vec4(sang,0.75)*vn*0.8*chop);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
