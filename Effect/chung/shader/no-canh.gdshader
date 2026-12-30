shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Lửa bung thành nhiều cánh quét trên mặt đất, giữa có quầng chớp và các vệt sáng dựng đứng, dưới có vòng sóng.

group_uniforms Hinh;
uniform float ban_kinh : hint_range(40.0, 200.0, 1) = 120.0; // Tầm cánh lửa
uniform float nghieng : hint_range(0.3, 1.0, 0.01) = 0.62; // Độ nghiêng
uniform float so_canh : hint_range(3.0, 12.0, 1) = 6.0; // Số cánh
uniform float manh_canh : hint_range(0.5, 6.0, 0.1) = 2.2; // Cánh thon
uniform float lua_chay : hint_range(0.0, 2.0, 0.01) = 1.0; // Lửa
uniform float vong_song : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng sóng
uniform float vet_dung : hint_range(0.0, 2.0, 0.01) = 1.0; // Vệt sáng đứng
uniform float cao_vet : hint_range(20.0, 200.0, 1) = 110.0; // Vệt sáng cao
uniform float chop : hint_range(0.0, 2.0, 0.01) = 1.0; // Chớp giữa
uniform float tan_lua : hint_range(0.0, 2.0, 0.01) = 1.0; // Tàn lửa

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.66, 0.42, 0.03); // Màu đậm
uniform vec3 giua : source_color = vec3(1.00, 0.82, 0.24); // Màu chính
uniform vec3 sang : source_color = vec3(1.00, 0.98, 0.82); // Màu sáng
uniform vec3 mau_lua : source_color = vec3(0.94, 0.39, 0.12); // Màu lửa
group_uniforms;

void fragment(){
	vec2 p=diem(UV),q=p/vec2(1.0,nghieng);float r=length(q),g=atan(q.y,q.x),R=ban_kinh,no=ra(t/0.45),tan=muot(0.42,0.98,t);vec4 o=vec4(0.0);
	float n=texture(nhieu,q*0.0055+vec2(0.0,-t*0.25)).r*0.6+texture(nhieu,q*0.014+vec2(0.4,t*0.3)).r*0.4,n2=texture(nhieu,vec2(g*0.4775,r*0.006-t*0.4)).r;
	if(vong_song>0.0){o=quang((1.0-smoothstep(R*0.2*no,R*0.72*no+1.0,r))*0.55*vong_song*(1.0-tan),toi,giua,sang,0.5);for(float i=0.0;i<4.0;i+=1.0){float b=(r-R*(0.26+0.15*i)*no)/(R*0.022);o=tren(lop(exp(-b*b)*(0.5+0.8*n2)*vong_song*(1.0-tan),toi,giua,sang,0.82),o);}}
	// cánh lửa: rộng dần rồi tơi ra ở đầu, tan theo nhiễu
	float a=pow(0.5+0.5*cos(g*so_canh+(n-0.5)*2.2+0.5*3.1416*(1.0-no)),manh_canh),x=r/(R*mix(0.35,1.0,no)),th=a*smoothstep(0.02,0.30,x)*(1.0-smoothstep(0.50,1.0,x+(0.5-n)*0.40))*(0.45+1.0*n);
	th*=mix(1.0,smoothstep(tan*0.8-0.30,tan*0.8+0.20,n),step(0.001,tan));o=tren(quang(clamp(th*lua_chay*1.35,0.0,1.0),mau_lua*0.62,mau_lua,mix(mau_lua,giua,0.65),0.80),o);
	float ch=exp(-dot(p,p)/(R*R*0.050*(0.5+no)))*chop*(1.0-muot(0.30,0.80,t));o=tren(quang(min(ch*1.25,1.1),toi,giua,sang,0.80),o);ch=min(exp(-dot(p,p)/(R*R*0.012))*1.2,1.0)*chop*(1.0-muot(0.2,0.6,t));ch=min(ch,1.0);o=tren(vec4(mix(sang,vec3(1.0),0.7)*ch,ch*0.85),o);
	if(vet_dung>0.0){float s=0.0;for(float i=0.0;i<14.0;i+=1.0){vec2 z=bam(i*3.7+hat_giong+1.0);float k=clamp((t-0.12-0.12*z.y)/0.6,0.0,1.0),X=((i+z.x)/14.0-0.5)*R*0.72,H=cao_vet*(0.45+0.6*z.y)*ra(k*1.8),y=(12.0-p.y)/max(H,1.0);s+=exp(-pow((p.x-X)/1.3,2.0))*smoothstep(-0.05,0.10,y)*pow(max(1.0-y,0.0),0.8)*(1.0-muot(0.55,1.0,k));}
		s=min(s*vet_dung,1.0);o=tren(quang(s*0.95,toi,giua,sang,0.86),o);}
	if(tan_lua>0.0){float s=0.0;for(float i=0.0;i<34.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong),z2=bam(i*4.7+2.0);float k=clamp((t-0.10-0.25*z2.x)/0.6,0.0,1.0),gg=z.x*PI2;s+=dom(p-vec2(cos(gg),sin(gg)*nghieng)*R*(0.25+0.65*z.y)*(0.7+0.4*k)+vec2(0.0,k*34.0*z2.y),1.3+1.8*z2.y)*sin(k*3.1416);}
		s=min(s*tan_lua,1.0);o=cong(o,vec4(mix(giua,sang,0.6)*s,s*0.7));}
	COLOR=cuoi(o*muot(-0.05,0.05,t)*(1.0-muot(0.86,1.0,t)))*COLOR.a;
}
