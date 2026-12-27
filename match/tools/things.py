"""Common things people sell: how to say one, the words in a listing's name that mean it, and what it can be mixed up with.
A group is only ever used against another one when they don't share a family, so a dress is never mistaken for a skirt."""
THINGS = """
clothes|a dress|dress,dresses,gown,gowns,jumpsuit,boubou,bubu,kaftan,abaya,jalabiya
clothes|a shirt|shirt,shirts,polo,blouse,top,tops,t-shirt,tshirt,tee,tees,singlet,vest,jersey,jerseys
clothes|a pair of trousers|trouser,trousers,jeans,pants,joggers,chinos,shorts,leggings,palazzo,cargo
clothes|a skirt|skirt,skirts
clothes|a jacket|jacket,jackets,hoodie,hoodies,sweater,sweatshirt,cardigan,blazer,suit,coat
clothes|underwear|boxers,bra,bras,panties,underwear,lingerie,nightwear,pyjamas,pajamas
clothes|a piece of fabric|fabric,ankara,lace,aso oke,aso ebi,material,materials,wrapper,adire
clothes|a hijab|hijab,hijabs,scarf,veil,shawl,headtie,turban
clothes|a pair of socks|socks,stockings
clothes|a tie|necktie,bow tie
headwear|a cap|cap,caps,hat,hats,beanie,fila,helmet
shoes|a pair of shoes|shoe,shoes,dress pump,dress pumps,stilettos,brogues,sneaker,sneakers,loafers,heels,boots,boot,canvas shoes,trainers
shoes|a pair of slippers|slippers,slipper,slides,sandals,sandal,palm slippers,crocs,flip flops
bags|a handbag|handbag,handbags,purse,clutch,tote,tote bag
bags|a backpack|backpack,backpacks,school bag,rucksack,laptop bag
bags|a suitcase|suitcase,suitcases,luggage,travelling bag,traveling bag,travel box
bags|a wallet|wallet,wallets,card holder
watch|a wristwatch|watch,watches,wristwatch,smartwatch
jewellery|a necklace|necklace,necklaces,chain,chains,pendant
jewellery|a pair of earrings|earrings,earring
jewellery|a ring|wedding ring,rings,engagement ring
jewellery|a bracelet|bracelet,bracelets,bangle,bangles,anklet,beads
glasses|a pair of glasses|glasses,sunglasses,sunshades,eyeglasses,spectacles
phone|a phone|phone,phones,smartphone,iphone,android,infinix,tecno,itel,redmi
phone|a tablet|tablet,ipad
phone|a phone case|phone case,phone pouch,screen guard,screen protector
computer|a laptop|laptop,laptops,macbook,chromebook
computer|a computer keyboard|keyboard,keyboards
computer|a computer mouse|mouse
computer|a computer screen|monitor,television,tv
computer|a printer|printer
sound|a pair of headphones|headphone,headphones,headset
sound|a pair of earbuds|earbuds,earpods,airpods,earphone,earphones,earpiece
sound|a speaker|speaker,speakers,sound bar,home theatre
power|a power bank|power bank,powerbank
power|a charger|charger,chargers,adapter
power|a cable|cable,cables,cord
power|an extension box|extension,extension box,socket
light|a lamp|lamp,lamps,bulb,torch,lantern,ring light,led light
air|a fan|fan,standing fan,table fan,rechargeable fan
camera|a camera|camera,cameras,tripod
games|a game controller|game pad,gamepad,controller,playstation,ps4,ps5,xbox
cooking|a cooking pot|pot,pots,cooker,pressure cooker,rice cooker
cooking|a frying pan|frying pan,pan,pans
cooking|a gas stove|gas stove,hot plate,burner,stove,gas cylinder
cooking|a blender|blender,blenders,grinder,mixer,food processor
cooking|an electric kettle|kettle,kettles
cooking|a microwave|microwave,oven,toaster,air fryer
cooking|a knife|knife,knives
table|a cup|cup,cups,mug,mugs
table|a water bottle|bottle,bottles,water bottle,flask,thermos
table|a plate|plate,plates,dish set,bowl,bowls,tray
table|a set of spoons|spoon,spoons,forks,cutlery
table|a food container|cooler,food flask,lunch box,lunchbox,food container
washing|a bucket|bucket,buckets,basin,bowl
washing|a broom|broom,mop,brush
washing|a clothes iron|pressing iron,steam iron,iron
bedding|a bedsheet|bedsheet,bedsheets,bed sheet,duvet,blanket
bedding|a pillow|pillow,pillows,throw pillow
bedding|a mattress|mattress,foam
bedding|a towel|towel,towels
bedding|a curtain|curtain,curtains
seats|a chair|chair,chairs,stool,armchair
seats|a sofa|sofa,couch,settee
tables|a table|table,desk,tables
storage|a wardrobe|wardrobe,shelf,shoe rack,rack,cupboard
fridge|a fridge|fridge,refrigerator,freezer
rug|a rug|rug,carpet,prayer mat,mat
mirror|a mirror|mirror
umbrella|an umbrella|umbrella,raincoat
paper|a book|book,books,textbook,novel,textbooks,bible,quran
paper|a notebook|notebook,notebooks,exercise book,jotter,diary
paper|a pen|pen,pens,pencil,pencils,biro,marker
paper|a calculator|calculator,scientific calculator
hair|a wig|wig,wigs,hair,weave,weavon,frontal,closure,attachment,braids
hair|a hair dryer|hair dryer,dryer,straightener,hair straightener,curler
hair|a hair clipper|clipper,clippers,shaver,trimmer
hair|a comb|comb,hair brush
beauty|a bottle of perfume|perfume,perfumes,body spray,fragrance,cologne,oil perfume
beauty|a tube of lipstick|lipstick,lip gloss,lipgloss,lip balm
beauty|a make-up set|makeup,make-up,foundation,powder,eyeshadow,concealer,mascara,lashes,palette
beauty|a bottle of cream|cream,lotion,body lotion,body cream,serum,sunscreen,moisturizer,shea butter
beauty|a bar of soap|soap,black soap
beauty|a bottle of shampoo|shampoo,conditioner,hair cream,hair oil
beauty|nail polish|nail polish,press on nails,nails
beauty|a toothbrush|toothbrush,toothpaste
baby|a baby’s bottle|feeding bottle,baby bottle,feeder
baby|a pack of nappies|diaper,diapers,nappies,pampers
baby|a pushchair|stroller,baby walker,pram
toys|a teddy bear|teddy,teddy bear,plush
toys|a toy|toy,toys,doll,lego,toy car
sport|a football|football,ball,basketball
sport|a dumbbell|dumbbell,dumbbells,skipping rope,yoga mat
sport|a bicycle|bicycle,bike
sport|a motorcycle|motorcycle,okada
music|a guitar|guitar,piano,drum
tools|a hand tool|screwdriver,hammer,spanner,drill,toolbox,pliers
gifts|a bunch of flowers|flowers,flower,bouquet
gifts|a gift box|gift box,gift,hamper,surprise package
gifts|a picture frame|frame,picture frame,portrait
food|fruit|apples,oranges,bananas,mango,fruit
food|a bag of rice|rice,beans,garri,semovita,flour
food|a pack of snacks|biscuit,biscuits,chin chin,popcorn,plantain chips,snacks,sweets,chocolate,cake
food|a drink|juice,zobo,drink,drinks,yoghurt,yogurt
food|a pack of noodles|noodles,indomie,spaghetti,pasta
food|a jar of spice|spice,spices,pepper,honey,palm oil,groundnut oil,seasoning
""".strip().splitlines()
THINGS = [dict(family=f, say=s, words=w.split(',')) for f, s, w in (l.split('|') for l in THINGS)]
# Pictures of nothing in particular. When one of these wins, there's nothing to say.
OTHER = ['a person', 'a face', 'a room', 'the floor', 'a wall', 'a hand', 'a street', 'a screenshot', 'text on a page', 'a logo', 'a cardboard box', 'a plastic bag', 'a table with many things', 'a shop full of goods', 'a shelf of products', 'a blurry picture', 'the sky', 'an animal', 'a car', 'a plain colour', 'a pattern']
