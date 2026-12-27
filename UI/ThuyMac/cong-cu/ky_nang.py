"""Mô tả icon kỹ năng, mỗi khối là một nhánh phái. Dòng: mã icon, loại (R đòn đánh, B bị động, G hỗ trợ), hình vẽ."""
MO_TA='''
thieu-lam-dao
432 R broad monk's sabre slashing downward with a crescent arc
443 B upright broad sabre with a cloth tied to its ring pommel
452 B muscular figure stretching, glowing meridian lines through the body
426 G golden arhat statue with a radiant halo ring
439 R broken sabre blade bursting through flames
450 B dragon head and tiger head facing each other
441 G bodhi leaf glowing above two joined palms
436 B single thick swirling breath ring of energy
449 R huge curved sabre splitting a rock
442 B giant open Buddha palm surrounded by drifting leaves
428 B lotus throne with a small glowing pearl above
431 G coiled dragon asleep around a bronze bell
thieu-lam-con
440 R long wooden staff sweeping in a wide circle
444 B upright monk's staff with metal ringed ends
446 R roaring lion head with sound waves
433 R two crossed staffs striking with an impact flash
427 B wrathful guardian deity face, calm and unmoving, flames behind
451 B glowing human spine and ribcage
429 B bearded monk facing a cave wall in meditation, seen from behind
435 R spinning staff leaving star sparks
448 B faceless translucent Buddha silhouette
453 R drunken monk leaning back with a wine gourd and staff
thien-vuong-thuong
654 R spear thrust with a falling wild goose
666 B upright red-tasselled spear
653 R spear tip piercing straight towards the viewer with shock rings
657 B still water drop making one ripple
670 R three overlapping spear-tip crescents
660 B lightning bolt splitting a cloud
667 G war drum with a flag behind it
662 B armoured warrior torso with a rising aura
675 R spear flying past a crescent moon like a shooting star
668 B warrior silhouette with slashes radiating in all directions
649 R spear wrapped by a spinning dragon of lightning
661 G charging armoured horse head
thien-vuong-chuy
669 R round war hammer trailing clouds
664 B two crossed round-headed war hammers
674 R hammer swung sideways with wind streaks
663 B kneeling giant holding up a boulder
658 G large golden bell covering a standing figure
652 B upside-down mountain floating in the sky
650 R warrior leaping down on a dragon with a hammer
673 B glowing fierce eyes behind a dark helmet
672 B severed dragon horn and claw marks
651 G two palms turning a sphere of force aside
duong-mon-bay
595 R ring of sharp bone spikes rising from the ground
609 B open iron jaw trap
602 G figure melting into three shadow streaks
597 R iron hook on a chain rising from a dark pit
613 R slim throwing knife flying with a silk ribbon
618 R dark whirlpool pulling in small stars
592 R thorny vines wrapping around an ankle
615 B heart-shaped ink flame with a tiny skull inside
600 R several metal rings colliding with sparks
593 B jagged short blade dripping dark liquid
598 B bronze gear mechanism
612 G web of crossing shadow lines with a glowing centre
duong-mon-tien
620 R crossbow bolt flying into a heart-shaped target
610 B small ornate hand crossbow
594 G blade tip dipped into a small poison bottle
611 R great net of fine threads falling from above
605 R curved throwing blade cutting a taut cord
619 B closed hand controlling a floating drop of venom
614 B half-smiling half-crying demon mask
591 R shower of many needles bursting like pear blossoms
616 B single open eye glowing inside a hollow heart shape
604 B fan of light beams from one point
617 R long coffin nail wreathed in ghostly smoke
ngu-doc-dao
754 R blood-red curved dagger with dripping edge
749 B hooked tribal sabre with a snake-shaped hilt
752 R faint transparent beetle outline
745 B dark bubbling cauldron
731 R scorpion tail stinger striking
748 B fat ghostly larva in smoke
747 B swarm of tiny insects around a dark heart
750 B ancient book with a centipede on its cover
753 R cold crescent slash over a dark moon
742 B large spider on its web
757 G glowing jade toad
738 R paper talisman with an insect silhouette on it
ngu-doc-chuong
740 R open dark palm with sand flowing from its fingers
751 B palm print marked with a snake spiral
736 B three long venomous thorns
744 B small silver spider hanging from one thread
746 R claw-like hand crushing cracked earth
737 B snake shedding its skin
733 B ghostly mask emitting pale rays
732 B clay jar with insects crawling out
755 R skeletal wind-like hand reaching out
739 B cracked bone with acid drops
741 R soft open palm above a dissolving bone
756 R two trees exchanging roots, one withered and one blooming
nga-my-chuong
293 R palm strike pushing snowflakes through a cloud
280 B elegant open palm with a lotus petal
278 G willow branch in a slender white vase
285 G two hands holding a glowing lotus heart
298 R four coloured energy wisps merging into one point
277 B endless knot glowing
291 B smooth stream flowing around a stone
282 B wide-open sutra scroll with light rising
281 R frosty wind shattering a mirror
299 B many small Buddha halos merging into one large halo
284 G Buddha light wheel behind a sword
301 G flower hidden beneath a large leaf
nga-my-phu-tro
286 R large temple bell with strong sound waves
292 G glowing butterfly in dream mist
294 G many-petalled golden lotus seen from above
283 G seated Buddha silhouette radiating light over mountains
276 B string of prayer beads around a sutra book
296 G wooden fish drum with gentle sound waves
289 R sword whose shadow is a ray of holy light
287 G calm crane inside a ring of clean breath
thuy-yen-kiem
51 R whirlwind of snow with a thin sword inside
48 B slender elegant sword with a snowflake guard
54 B figure enclosed in an ice crystal shell
60 G faint white silhouette vanishing in snowfall
41 R great curling ocean wave
59 B frozen silent moon over an icy lake
61 G single red plum blossom on snow
42 B glowing ice heart
45 R graceful fairy silhouette with long ribbons and a sword
52 B cloud breaking into snowflakes
58 G circle of hidden ice blades pointing inward
55 G ornate jade water-chestnut mirror with frost
thuy-yen-dao
50 R two curved short blades scattering petals and snow
47 B pair of crossed slender curved sabres
62 G crouching figure under a snow-covered cloak
56 R falling meteor over a dark field
44 B elegant profile silhouette reflected in ice
43 B jade-like hand holding an ice crystal
46 R footprints of ice with a blade flash
57 B endless frozen landscape with icy peaks
53 B wild goose flying home toward the moon
49 G two red love-beans tied by a silk thread
'''
LOAI={'R':'RED','B':'BLUE','G':'GOLD'}
BO={}
for khoi in MO_TA.strip().split('\n'):
    p=khoi.split(' ',2)
    if len(p)==1: BO[p[0]]=nay=[]
    else: nay.append((p[0]+'-1',f'{LOAI[p[1]]}: {p[2]}'))
