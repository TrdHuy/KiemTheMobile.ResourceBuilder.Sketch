shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Chỉ lực: tia mảnh thuôn hai đầu bay theo hướng, có thể xoắn khí quanh thân, xé đuôi, lóe sao ở đầu. Lặp được, dùng cho 16 hướng.

group_uniforms Hinh;
uniform float dai_tia : hint_range(30.0, 300.0, 1) = 160.0; // Chiều dài tia
uniform float day_tia : hint_range(0.5, 24.0, 0.1) = 3.0; // Bề dày
uniform float dinh : hint_range(-0.8, 0.95, 0.01) = 0.1; // Chỗ dày nhất, 1 là sát đầu
uniform float mui_nhon : hint_range(0.0, 1.0, 0.01) = 1.0; // Mũi nhọn
uniform float lui : hint_range(-120.0, 120.0, 1) = 0.0; // Lùi về sau
uniform float hao_quang : hint_range(0.0, 2.0, 0.01) = 1.0; // Hào quang
uniform float duoi_xe : hint_range(0.0, 2.0, 0.01) = 0.0; // Đuôi xé
uniform float xoan : hint_range(0.0, 24.0, 0.1) = 0.0; // Khí xoắn quanh thân
uniform float so_song : hint_range(1.0, 8.0, 1) = 3.0; // Số vòng xoắn
uniform float sao_dau : hint_range(0.0, 2.0, 0.01) = 0.0; // Sao ở đầu tia
uniform float bui_sang : hint_range(0.0, 2.0, 0.01) = 0.6; // Bụi sáng
uniform float doi_mau : hint_range(0.0, 1.0, 0.01) = 0.0; // Đuôi đổi màu

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.08, 0.22, 0.66); // Màu đậm
uniform vec3 giua : source_color = vec3(0.20, 0.62, 0.96); // Màu chính
uniform vec3 sang : source_color = vec3(0.76, 0.95, 1.0); // Màu sáng
uniform vec3 mau_duoi : source_color = vec3(0.42, 0.26, 0.96); // Màu đuôi
uniform vec3 mau_xoan : source_color = vec3(0.50, 0.96, 0.70); // Màu khí xoắn
group_uniforms;

// lớp khí mềm: trong, chỉ chỗ đậm nhất mới ngả sang màu sáng
vec4 mem(float e,vec3 a_,vec3 b_,vec3 c_,float duc){float a=smoothstep(0.0,mep_mem+0.35,e)*duc;vec3 c=mix(mix(a_,b_,smoothstep(0.02,0.42,e)),c_,smoothstep(0.62,1.30,e)*0.85);return vec4(c*a,a*0.80);}
void fragment(){
	vec2 p=diem(UV),u=vec2(cos(huong),sin(huong)),n=vec2(-u.y,u.x);if(n.y<-0.0001)n=-n;
	vec2 q=vec2(dot(p,u)+lui,dot(p,n));float L=dai_tia*0.5,x=q.x/L,f=clamp((x-dinh)/(1.0-dinh),0.0,1.0),b=clamp((x+1.0)/(dinh+1.0),0.0,1.0);vec4 o=vec4(0.0);
	float than=pow(b,1.25)*mix(sqrt(max(1.0-f*f,0.0)),pow(1.0-f,1.25),mui_nhon),trong=smoothstep(-1.0,-0.97,x)*(1.0-smoothstep(0.985,1.0,x));
	float n1=texture(nhieu,vec2(q.x*0.0055+t,q.y*0.020)).r,n2=texture(nhieu,vec2(q.x*0.013+t*2.0+0.3,q.y*0.045+0.5)).r,k=doi_mau*(1.0-smoothstep(-0.55,0.35,x));
	vec3 g=mix(giua,mau_duoi,k),d_=mix(toi,mau_duoi*0.5,k),s_=mix(sang,mix(mau_duoi,vec3(1.0),0.55),k);
	// quầng mềm theo thân
	float w=day_tia*1.5+3.5,e=exp(-pow(abs(q.y)/(w*(0.35+0.65*than)),2.0)*1.1)*than*trong;o=mem(e*(0.62+0.32*n1)*hao_quang,d_,g,s_,0.66);
	// đuôi bị gió xé thành sợi
	if(duoi_xe>0.0){float y=(q.y+(n1-0.5)*day_tia*0.8)/(day_tia*(0.9+0.9*(1.0-b))+1.0),l=exp(-y*y)*smoothstep(-1.0,-0.45,x)*(1.0-smoothstep(-0.15,0.65,x))*smoothstep(0.40,0.66,texture(nhieu,vec2(q.x*0.006+t,q.y*0.075)).r*0.7+n2*0.3);o=tren(mem(l*duoi_xe*1.2,d_,g,s_,0.80),o);}
	// khí xoắn: nửa sau thân vẽ trước, nửa trước vẽ sau
	vec4 truoc=vec4(0.0);
	if(xoan>0.0){for(float i=0.0;i<2.0;i+=1.0){float pha=(x*0.5+0.5)*so_song*PI2-t*PI2+i*3.1416,bd=xoan*than*(0.75+0.25*n1),y=sin(pha)*bd,dc=bd*cos(pha)*so_song*PI2/dai_tia,dd=abs(q.y-y)/sqrt(1.0+dc*dc);
			vec4 v=net_sang(dd,0.7,mau_xoan*0.35,mau_xoan,mix(mau_xoan,vec3(1.0),0.7),0.9)*smoothstep(-0.95,-0.6,x)*(1.0-smoothstep(0.62,0.92,x));if(cos(pha)>0.0)truoc=tren(v,truoc);else o=tren(v*0.55,o);}}
	// thân và lõi
	float h=day_tia*than,a=(1.0-smoothstep(h-0.6,h+0.9,abs(q.y)))*trong*smoothstep(0.02,0.18,than),lo=(1.0-smoothstep(h*0.15,h*0.70+0.5,abs(q.y)))*smoothstep(0.10,0.55,than);
	o=tren(vec4(mix(g,mix(s_,vec3(1.0),0.5),lo)*a,a*0.94)*mix(1.0,0.72+0.40*n2,smoothstep(3.0,9.0,day_tia)),o);o=tren(truoc,o);
	if(sao_dau>0.0){vec2 z=abs(q-vec2(L*mix(dinh,1.0,0.45),0.0));float c=0.88+0.12*sin(t*PI2),s=exp(-dot(z,z)/(14.0+day_tia*day_tia*1.6))+0.85*exp(-z.x*0.75-z.y*0.13/c)+0.85*exp(-z.y*0.75-z.x*0.13/c);s=min(s*sao_dau*c,1.0);o=tren(vec4(mix(sang,vec3(1.0),0.6)*s,s*0.76),o);}
	if(bui_sang>0.0){float s=0.0;for(float i=0.0;i<14.0;i+=1.0){vec2 z=bam(i*3.3+hat_giong),z2=bam(i*2.1+9.0);float kk=fract(z.x+t);s+=dom(q-vec2(mix(0.45,-0.98,kk)*L,(z.y-0.5)*(day_tia*1.6+7.0)*(0.7+1.2*kk)),0.9+1.0*z2.y)*sin(kk*3.1416);}
		s=min(s*bui_sang,1.0);o=cong(o,vec4(mix(s_,vec3(1.0),0.3)*s,s*0.7));}
	COLOR=cuoi(o)*COLOR.a;
}
