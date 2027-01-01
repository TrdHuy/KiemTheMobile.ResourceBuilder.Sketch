shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Nước lam trào lên từ vòng xoáy dưới đất, dựng thành cột vách trong có gợn sáng, dải sáng cuốn vòng lên đỉnh, bọt trắng tung rồi tan. Lặp được.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 80.0, 1) = 44.0; // Cột rộng
uniform float cao_cot : hint_range(40.0, 170.0, 1) = 84.0; // Cột cao
uniform float chan_nuoc : hint_range(0.0, 2.0, 0.01) = 1.0; // Chân nước
uniform float vach_nuoc : hint_range(0.0, 2.0, 0.01) = 1.0; // Vách nước
uniform float dai_cuon : hint_range(0.0, 2.0, 0.01) = 1.0; // Dải cuốn
uniform float bot_trang : hint_range(0.0, 2.0, 0.01) = 1.0; // Bọt trắng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.10, 0.12, 0.88); // Màu đậm
uniform vec3 giua : source_color = vec3(0.14, 0.62, 1.0); // Màu chính
uniform vec3 sang : source_color = vec3(0.90, 0.99, 1.0); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

// sao bốn cánh dài, thêm hai cánh chéo mờ
float sao4(vec2 c,float co,float dai){vec2 b=abs(c);return min(exp(-dot(c,c)/(co*co))+exp(-b.x*1.25-b.y/dai)+exp(-b.y*1.25-b.x/dai)+0.45*(exp(-abs(c.x+c.y)*1.0-length(c)*1.4/dai)+exp(-abs(c.x-c.y)*1.0-length(c)*1.4/dai)),1.0);}

void fragment(){
	vec2 p=diem(UV),g0=p-vec2(0.0,88.0);float len=ra(clamp((t-0.04)/0.42,0.0,1.0)),tat=1.0-smoothstep(0.80,0.99,t),no=mix(0.42,1.0,ra(clamp(t/0.26,0.0,1.0)))*mix(1.0,0.42,smoothstep(0.94,1.0,t)),sg=mix(1.0,0.36,smoothstep(0.78,0.98,t));vec4 o=vec4(0.0);vec2 d=g0/vec2(1.0,0.56);float r=length(d),a=atan(d.y,d.x),R=ban_kinh*no,n=may(p/7.0+vec2(0.0,t*3.0)),h=min_hat(p/1.6),to=min_hat(vec2(abs(a)*13.0+20.0,r/10.0-t*4.0));
	// chân nước xù quanh vòng xoáy
	o=vec4(toi,0.84)*(1.0-smoothstep(0.55,1.0,r/(R*2.0)+(0.5-to)*0.62))*(0.45+0.7*to)*0.92*sg*chan_nuoc;float v=0.0;for(float i=0.0;i<4.0;i+=1.0){float l=(r-R*(0.55+0.17*i))/(1.0+0.5*i);v+=exp(-l*l)*(0.35+0.65*smoothstep(-0.5,0.8,sin(a+t*8.0+i*1.9)));}o=cong(o,vec4(mix(giua,sang,0.35),0.90)*min(v,1.0)*0.86*sg*chan_nuoc);
	float bt=exp(-pow((r-R*0.98)/(R*0.26),2.0))*smoothstep(-0.35,0.5,sin(a))*smoothstep(0.30,0.56,h*0.6+n*0.5);o=cong(o,vec4(sang,0.95)*min(bt*1.8,1.0)*smoothstep(0.10,0.24,t)*sg*bot_trang);
	// vách cột: thành sáng hai bên, gợn ngang, miệng elip trên
	float H=cao_cot*len,W=ban_kinh*mix(1.02,0.86,clamp(-g0.y/max(cao_cot,1.0),0.0,1.0)),x=p.x/W,cung=0.56*W*sqrt(max(1.0-x*x,0.0))*0.62,tr=-H,duoi=cung,th=step(abs(x),1.0)*smoothstep(tr-cung*0.6-2.0,tr+7.0,g0.y+(n-0.5)*9.0)*(1.0-smoothstep(duoi-2.0,duoi+1.0,g0.y)),yy=clamp(-g0.y/max(H,1.0),0.0,1.0),ht=smoothstep(0.06,0.18,t)*tat;
	o=cong(o,vec4(mix(toi,giua,0.35+0.65*smoothstep(0.30,0.75,n)),0.78)*th*(0.46+0.60*pow(min(abs(x),1.0),3.0)+0.30*smoothstep(0.5,0.75,n))*ht*vach_nuoc);o=cong(o,vec4(mix(giua,sang,0.45),0.88)*exp(-pow((abs(x)-0.95)*W/2.0,2.0))*th*0.34*ht*vach_nuoc);float gn=may(vec2(x*2.2+cos(x)*2.0,g0.y/7.0+cung*0.12+t*9.0));o=cong(o,vec4(sang,0.8)*smoothstep(0.62,0.74,gn)*th*(1.0-yy*0.6)*0.60*ht*vach_nuoc);
	// dải cuốn: ruy băng xoắn đi lên
	float b=0.0,bq=0.0;for(float i=0.0;i<64.0;i+=1.0){float s=i/63.0,g=s*8.5-t*13.0,yc=mix(0.0,-cao_cot*1.16,clamp(len*1.15-0.15+s*0.15-(1.0-s)*0.42,0.0,1.0));vec2 c=vec2(cos(g)*ban_kinh*(0.98+0.10*s),yc+sin(g)*ban_kinh*0.30),u=g0-c;float w=0.35+0.65*smoothstep(-0.9,0.6,sin(g));b+=exp(-dot(u,u)/(2.5+5.0*s))*w*s;bq+=exp(-dot(u,u)/46.0)*w*s;}o=cong(o,vec4(giua,0.7)*min(bq*0.55,1.0)*0.75*ht*dai_cuon);o=cong(o,vec4(mix(giua,sang,0.75),0.93)*min(b,1.0)*ht*dai_cuon);
	float f=0.0;for(float i=0.0;i<90.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong),z2=bam(i*4.1+4.0);float g=i*2.39996+t*4.0,s=clamp((t-0.12-0.45*z2.x)/0.45,0.0,1.0),cao=mix(0.0,cao_cot*(0.45+0.80*z.y),ra(s));vec2 c=vec2(cos(g)*ban_kinh*(0.30+1.05*z.x)*(0.6+0.5*s),-cao+sin(g)*10.0);float nh=step(0.001,s)*(1.0-smoothstep(0.55+0.4*z2.y,0.75+0.4*z2.y,s));f+=dom(g0-c,0.7+0.8*z2.y*z2.y)*nh;}o=cong(o,vec4(sang,0.95)*min(f,1.0)*mix(1.0,tat,0.6)*(1.0-smoothstep(0.96,1.0,t))*bot_trang);
	vec2 e=g0+vec2(0.0,cao_cot*0.82);o=cong(o,vec4(sang,0.9)*(exp(-dot(e,e)/130.0)*(0.4+0.9*h)+0.6*sao4(e,2.0,7.0))*smoothstep(0.56,0.74,t)*(1.0-smoothstep(0.82,0.94,t))*bot_trang);COLOR=cuoi(net_chung(o,0.0,1.0,1.0))*COLOR.a;
}
