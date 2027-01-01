shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Vành sáng trên đất bung lớp lông lửa xanh vàng tua tủa, một vòng sáng dựng lên, bay cao rồi hóa ngọn lửa nhỏ.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 80.0, 1) = 50.0; // Vành rộng
uniform float dai_long : hint_range(20.0, 130.0, 1) = 74.0; // Lông dài
uniform float bay_cao : hint_range(20.0, 150.0, 1) = 98.0; // Vòng bay cao
uniform float long_lua : hint_range(0.0, 2.0, 0.01) = 1.0; // Lông lửa
uniform float vong_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng sáng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.26, 0.42, 0.02); // Màu đậm
uniform vec3 giua : source_color = vec3(0.58, 0.88, 0.05); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 1.0, 0.66); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV)-vec2(0.0,34.0),d=p/vec2(1.0,0.56);float r=length(d),a=atan(d.y,d.x),s=ra(t/0.34),tat=1.0-smoothstep(0.70,0.92,t);vec4 o=vec4(0.0);
	// lông lửa: sợi theo góc, bị nhiễu uốn, dài ngắn khác nhau
	vec2 u=d+(vec2(may(d/15.0+3.0),may(d/15.0+31.0))-0.5)*24.0*smoothstep(0.0,60.0,r);float ru=length(u),b=atan(u.y,u.x),R=ban_kinh*(0.72+0.10*s),dai=0.40+0.75*min_hat(vec2(b*5.0+40.0,1.0))+0.35*min_hat(vec2(b*17.0+90.0,2.0)),y=(ru-R*0.72)/(dai_long*dai*s+1.0),so=min_hat(vec2(b*26.0+150.0,ru/26.0-t*3.0)),so2=may(vec2(b*9.0+60.0,ru/22.0-t*2.0));
	float m=smoothstep(-0.18,0.06,y)*(1.0-smoothstep(0.15,1.0,y+0.55*(0.5-so))),tl=smoothstep(0.08,0.24,t)*tat;o=vec4(mix(mix(toi,giua,smoothstep(0.28,0.66,so2*0.6+so*0.45)),sang,0.55*exp(-pow(y/0.16,2.0))),0.88)*m*(0.38+0.85*smoothstep(0.28,0.68,so))*tl*long_lua;
	o=cong(o,vec4(mix(giua,sang,0.3),0.8)*exp(-pow((r-R*0.86)/(5.5),2.0))*(0.4+0.8*so2)*tl);o=cong(o,vec4(giua,0.35)*exp(-pow((r-R)/(ban_kinh*0.5),2.0))*0.42*tl);
	// vành sáng: nằm trên đất, dựng thành chữ U, khép lại rồi bay lên
	float nam=1.0-smoothstep(0.10,0.24,t),bay=ra((t-0.44)/0.26),W=mix(ban_kinh*0.86,19.0,smoothstep(0.24,0.62,t)),H=mix(mix(ban_kinh*0.72,ban_kinh*0.36,nam),26.0,smoothstep(0.40,0.62,t));vec2 c=p+vec2(0.0,mix(8.0*(1.0-nam),bay_cao,bay));float l=(length(c/vec2(W,H))-1.0)*min(W,H),ho=mix(smoothstep(-0.95,-0.55,c.y/H),1.0,max(nam,smoothstep(0.38,0.50,t))),tv=smoothstep(-0.03,0.04,t)*(1.0-smoothstep(0.80,0.90,t));
	float co=mix(3.6,1.7,smoothstep(0.30,0.60,t));o=cong(o,vec4(giua,0.6)*exp(-l*l/(co*co*9.0))*0.62*ho*tv*vong_sang);o=tren(vec4(mix(mix(giua,sang,0.6),sang,exp(-l*l/2.0)),0.97)*exp(-pow(l/co,4.0))*ho*tv*vong_sang,o);
	// hai vòng nhỏ đan nhau ở giữa
	float g=0.0;for(float i=-1.0;i<2.0;i+=2.0){vec2 w=xoay(i*0.35)*(p+vec2(i*9.0,20.0))/vec2(0.62,1.0);g+=exp(-pow((length(w)-27.0)/1.9,2.0));}o=cong(o,vec4(mix(giua,sang,0.5),0.85)*min(g,1.0)*0.86*smoothstep(0.32,0.40,t)*(1.0-smoothstep(0.50,0.60,t))*vong_sang);
	// ngọn lửa nhỏ trên đỉnh
	vec2 f=(p+vec2(0.0,bay_cao+38.0))/vec2(13.0,20.0);float nf=min_hat(p/4.0+vec2(0.0,t*22.0)),mf=1.0-smoothstep(0.45,1.0,length(f)+(0.5-nf)*0.95);o=cong(o,vec4(mix(vec3(0.04,0.60,0.16),sang,smoothstep(0.55,0.85,nf)*mf*0.8),0.86)*mf*smoothstep(0.62,0.72,t)*(1.0-smoothstep(0.93,1.0,t)));COLOR=cuoi(net_chung(o,0.0,1.0,1.0))*COLOR.a;
}
