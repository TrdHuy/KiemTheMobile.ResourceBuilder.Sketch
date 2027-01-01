shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Đôi ngoe độc lục khép lại trên cục khí sáng trắng giữa vầng ô liu, gai hồng rồi tím bắn tứ phía, sao trắng văng ra.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(30.0, 90.0, 1) = 62.0; // Vầng rộng
uniform float vang_khi : hint_range(0.0, 2.0, 0.01) = 1.0; // Vầng khí
uniform float doi_ngoe : hint_range(0.0, 2.0, 0.01) = 1.0; // Đôi ngoe
uniform float gai : hint_range(0.0, 2.0, 0.01) = 1.0; // Gai
uniform float sao : hint_range(0.0, 2.0, 0.01) = 1.0; // Sao

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.02, 0.16, 0.02); // Màu đậm
uniform vec3 giua : source_color = vec3(0.08, 0.74, 0.10); // Màu chính
uniform vec3 sang : source_color = vec3(0.88, 1.0, 0.86); // Màu sáng
uniform vec3 mau_o_liu : source_color = vec3(0.24, 0.34, 0.02); // Màu vầng
uniform vec3 mau_hong : source_color = vec3(0.78, 0.44, 0.74); // Màu gai đầu
uniform vec3 mau_tim : source_color = vec3(0.32, 0.03, 0.32); // Màu gai sau
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

// sao bốn cánh dài, thêm hai cánh chéo mờ
float sao4(vec2 c,float co,float dai){vec2 b=abs(c);return min(exp(-dot(c,c)/(co*co))+exp(-b.x*1.25-b.y/dai)+exp(-b.y*1.25-b.x/dai)+0.45*(exp(-abs(c.x+c.y)*1.0-length(c)*1.4/dai)+exp(-abs(c.x-c.y)*1.0-length(c)*1.4/dai)),1.0);}

void fragment(){
	vec2 p=diem(UV),c=p-vec2(0.0,4.0);float r=length(c),hien=smoothstep(0.10,0.26,t),tat=1.0-smoothstep(0.64,0.92,t),n=may(p/7.0+vec2(t,2.0)),n2=min_hat(p/2.2+5.0),sg=smoothstep(0.30,0.42,t)*(1.0-smoothstep(0.52,0.64,t)),k=ra((t-0.16)/0.5);vec4 o=vec4(0.0);
	o=vec4(mix(mau_o_liu,giua,0.12*n),0.78)*exp(-pow(r/(ban_kinh*mix(0.62,0.92,k)),2.0)*1.5)*0.92*hien*tat*vang_khi;
	vec2 b=(c-vec2(0.0,14.0))/vec2(1.35,0.72);o=tren(vec4(0.03,0.07,0.03,0.92)*(1.0-smoothstep(0.35,1.0,length(b)/(ban_kinh*0.40)+(0.5-n)*0.8))*0.82*hien*(1.0-smoothstep(0.78,1.0,t))*vang_khi,o);
	// phần khói ở trên là lớp mềm, không kẻ nét toon
	vec4 mem=o*((1.0-pow(1.0-min(o.a,0.995),1.8))/max(o.a,0.002));o=vec4(0.0);
	// gai: hồng lúc đầu, tím khi bay xa
	float f=0.0;for(float i=0.0;i<13.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong);float g=(i+z.x*0.9)/13.0*PI2,s0=ban_kinh*(0.30+(0.10+1.35*z.y)*k),L=ban_kinh*(0.30+0.62*z.x);vec2 u=vec2(cos(g),sin(g));float x=(dot(c,u)-s0)/L,y=abs(dot(c,vec2(-u.y,u.x)));f+=(1.0-smoothstep(0.2,1.0,y/(1.7*max(1.0-x,0.0)+0.12)))*step(0.0,x)*step(x,1.0);}o=cong(o,vec4(mix(mau_hong,mau_tim,smoothstep(0.46,0.62,t)),0.90)*min(f,1.0)*0.92*smoothstep(0.18,0.30,t)*(1.0-smoothstep(0.66,0.82,t))*gai);
	// cục khí giữa
	float bl=1.0-smoothstep(0.45,1.0,length((c-vec2(0.0,3.0))/vec2(1.0,0.95))/(ban_kinh*0.36)+(0.5-n2)*0.55);o=tren(vec4(mix(mix(toi,giua,smoothstep(0.25,0.65,n2)),sang,sg*(0.35+0.75*n2)),0.94)*bl*hien*(1.0-smoothstep(0.58,0.86,t))*doi_ngoe,o);
	// đôi ngoe: hai sừng cong đối xứng khép xuống
	float yk=mix(-34.0,-12.0,smoothstep(0.14,0.38,t)),ng=0.0,na=0.0;for(float i=-1.0;i<2.0;i+=2.0){vec2 q=vec2((c.x)*i,c.y-yk);float y1=clamp((q.y+16.0)/38.0,0.0,1.0),xx=13.0+6.5*sin(y1*3.0)-5.0*y1,w=1.0+4.6*sin(pow(y1,0.7)*3.14),dd=abs(q.x-xx)-w;float e=(1.0-smoothstep(-0.6,0.8,dd))*step(-16.0,q.y)*step(q.y,22.0);ng=max(ng,e);na=max(na,e*smoothstep(-w,w*0.6,q.x-xx));}
	float hg=smoothstep(0.10,0.22,t)*(1.0-smoothstep(0.52,0.70,t));o=cong(o,vec4(giua,0.6)*exp(-dot(c,c)/500.0)*0.42*hg*doi_ngoe);o=tren(vec4(mix(mix(giua*0.7,giua*1.2,na),mix(vec3(0.72,1.0,0.70),vec3(1.0),na),sg),0.95)*ng*(0.75+0.3*n2)*hg*doi_ngoe,o);
	float s=0.0;for(float i=0.0;i<26.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong+5.0),z2=bam(i*4.3+3.0);float g=i*2.39996;vec2 e=c-vec2(cos(g),sin(g))*ban_kinh*(0.25+1.15*z.x*k);s+=(exp(-dot(e,e)/(0.8+2.4*z2.x))+sao4(e,0.8,0.8+2.2*z2.y*z2.y))*(0.25+0.75*abs(sin(t*9.0+z2.x*6.3)));}o=cong(o,vec4(1.0,1.0,0.92,0.95)*min(s,1.0)*smoothstep(0.26,0.40,t)*(1.0-smoothstep(0.66,0.82,t))*sao);COLOR=cuoi(tren(net_chung(o,0.0,1.0,1.0),mem))*COLOR.a;
}
