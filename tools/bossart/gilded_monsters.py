"""
The realm's regular monsters, gilded: drawn on the heroes' own pixel (5px, a small grid of chunky pixels), in deep
jewel colours with gold trim and glowing eyes, shaded light and dark per colour exactly as the Gilded heroes are
(heroes_polished.polish). Their attack is a pose (a crouch, then a lunge), with no glow or flash.

Each design faces right. Z is gold, E eyes, S skin (the heroes' skin tone), B boots; other capitals are materials
(lit and shaded automatically), lower case a material's own dark.

    python3 tools/bossart/gilded_monsters.py sheet.png        every monster beside a gilded hero
"""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from canvas import Canvas
import heroes_polished as hp

Z = 0xe0b040
SCALE = 5

D = {}


def m(name, rows, pal):
    D[name] = (rows, pal)


# ------------------------------------------------------------------ people
m('bandit', ["..HHHH...", ".HHHHHH..", ".HSESEH.W", ".MMMMMM.W", "CCCZZCCSZ", ".CCCCCC..", ".LLZZLL..", ".LL..LL..",
             ".BB..BB.."],
  {'H': 0x7a2a2a, 'M': 0x2a2a34, 'C': 0x6a4a2a, 'L': 0x3a2a1a, 'W': 0xd8d8e8, 'E': 0x101010, 'S': 1, 'B': 0x2a1a10})
m('bandit_leader', ["...HHHF..", "..HHHHHF.", "HHHHHHHHH", ".HSESEH.W", ".MMMMMM.W", "RRRZZRRSZ", "RRRZZRR..",
                    ".LLZZLL..", ".LL..LL..", ".BB..BB.."],
  {'H': 0x3a2a3a, 'F': 0xe03040, 'M': 0x2a2a34, 'R': 0x9a1a2a, 'L': 0x3a2a1a, 'W': 0xd8d8e8, 'E': 0x101010, 'S': 1,
   'B': 0x2a1a10})
m('cultist', ["...RR....", "..RRRR...", ".RRRRRR..", ".RkEkER..", ".RRkkRR.W", "RRRZZRRSW", ".RRZZRR.Z", ".RRRRRR..",
              "RRRRRRRR.", ".BB..BB.."],
  {'R': 0x9a1a2a, 'k': 0x1a0a10, 'E': 0xffe040, 'W': 0xd8d8e8, 'S': 1, 'B': 0x1a1010})
m('dwarf', ["..HHHH..A", ".HHZZHH.A", ".HSESEH.W", ".RRRRRR.W", "CRRRRRRSW", "CCRRRRC.W", "CCCZZCC..", ".CC..CC..",
            ".BB..BB.."],
  {'H': 0xa0a0b0, 'R': 0xc84a20, 'C': 0x2a4a9a, 'A': 0xc0c8d8, 'W': 0x8a5a2a, 'E': 0x101010, 'S': 1, 'B': 0x2a1a10})
m('dwarf_king', ["..Z.Z.Z..AA", "..ZZZZZ..AA", "..SESES...L", ".YYYYYYY..L", "PPYYYYYPPSL", "PPPYYYPPP.L",
                 "PPPPZPPPP..", "PPPZZZPPP..", ".PPPPPPP...", ".PP...PP...", ".BB...BB..."],
  {'Y': 0xf0ecd8, 'P': 0x6a2a9a, 'A': 0xc0c8d8, 'L': 0x8a5a2a, 'E': 0x101010, 'S': 1, 'B': 0x2a1a10})
m('elf', ["..GGGG.W.", ".GGGGGG.W", "SGSESEG.W", "..SSSS..W", "GGGZZGGSW", ".GGZZGG.W", ".GGGGGG.W", ".LL..LL..",
          ".BB..BB.."],
  {'G': 0x2a7a4a, 'L': 0x5a4a2a, 'W': 0x8a5a2a, 'E': 0x101010, 'S': 1, 'B': 0x3a2a14})
m('hobbit', ["..HHHH..", ".HHHHHH.", ".HSESEH.", "..SSSS..", "GGGZZGGS", ".GGGGGG.", "..S..S..", ".SS..SS."],
  {'H': 0x6a3a1a, 'G': 0x3a7a3a, 'E': 0x101010, 'S': 1})
m('pirate', ["..RRRR...", ".RRRRRRR.", "..SESE..A", "..SSSS..A", "TRTRTRTSZ", ".TRTRTR..", ".LLZZLL..", ".LL..LL..",
             ".BB..BB.."],
  {'R': 0xc02a2a, 'T': 0xf0ecf0, 'L': 0x2a3a6a, 'A': 0xc0c8d8, 'E': 0x101010, 'S': 1, 'B': 0x2a1a10})
m('pirate_brawler', ["...SSSS...", "..SSSSSS..", "..SESSES..", "..SSmmSS..", "SSTTTTTTSS", "SS.TTTT.SS", "ZZ.TZZT.ZZ",
                     "...LLLL...", "...L..L...", "..BB..BB.."],
  {'T': 0x2a4a9a, 'm': 0x8a3a2a, 'L': 0x3a2a1a, 'E': 0x101010, 'S': 1, 'B': 0x2a1a10})
m('pirate_captain', ["..KKKKK...", "KKKZKKKKK.", "..SESES..A", "..SSSSS..A", "RRRZZZRRSA", ".RRRZRRR..", ".RRRZRRR..",
                     "..LL.LL...", "..LL.LL...", "..BB.BB..."],
  {'K': 0x2a2a34, 'R': 0x9a1a2a, 'L': 0xe8e0d0, 'A': 0xc0c8d8, 'E': 0x101010, 'S': 1, 'B': 0x1a1a1a})
m('royal_guard', ["...RR...A", "..HHHH.AA", ".HHHHHH.L", ".HEhEhH.L", "ZTTZZTTSL", ".TTZZTT.L", ".TTTTTT.L", ".GG..GG..",
                  ".BB..BB.."],
  {'R': 0xe03040, 'H': 0xd8d8e4, 'h': 0x7a7a8a, 'T': 0xb02a3a, 'G': 0xa0a0b0, 'A': 0xc0c8d8, 'L': 0x6a4a2a,
   'E': 0x101010, 'B': 0x2a2a30})
m('siege_soldier', ["..HHHH..A", ".HHHHHH.L", ".HEhEhHQQ", ".hHHHHhQQ", "MMMZZMMQQ", ".MMMMMMQQ", ".MMZZMMQQ", ".GG..GG..",
                    ".GG..GG..", ".BB..BB.."],
  {'H': 0x9a9aa8, 'h': 0x5a5a68, 'M': 0x7a7a88, 'Q': 0xb02a3a, 'G': 0x5a5a68, 'A': 0xc0c8d8, 'L': 0x6a4a2a,
   'E': 0x101010, 'B': 0x2a2a30})
m('star_guard', ["...ZZ...Z", "..HHHH..A", ".HHHHHH.L", ".HEEEEH.L", "ZHHHHHHSL", ".TTZZTT.L", ".TTTTTT.L", ".TZTTZT..",
                 ".GG..GG..", ".BB..BB.."],
  {'H': 0x3a4ab0, 'T': 0x2a2a7a, 'G': 0x8a8aa0, 'A': 0xd8e0ff, 'L': 0x6a5a8a, 'E': 0x80e0ff, 'S': 1, 'B': 0x1a1a2a})

# ------------------------------------------------------------------ greenskins and brutes
m('goblin', ["G.GGGG.G.", ".GGGGGG..", ".GEGGEG.W", "..GmmG..W", ".LLLLLLGZ", ".LLZZLL..", "..L..L...", ".BB..BB.."],
  {'G': 0x5aa03a, 'm': 0x2a1a0a, 'L': 0x6a4a2a, 'W': 0xd8d8e8, 'E': 0xffe040, 'B': 0x2a1a10})
m('goblin_chief', ["..ZWZWZ..", "G.GGGG.G.", ".GGGGGG.K", ".GEGGEG.K", "..GmmG..K", "RRRZZRRGZ", ".RRRRRR..",
                   ".RRZZRR..", "..L..L...", ".BB..BB.."],
  {'G': 0x5aa03a, 'm': 0x2a1a0a, 'R': 0x9a2a2a, 'K': 0x6a4a2a, 'W': 0xf0e8d0, 'L': 0x6a4a2a, 'E': 0xffe040,
   'B': 0x2a1a10})
m('loot_goblin', [".KKKK....", "KKZKKK...", "KKKKKKGGG", "KKKZKKGEG", "KKKKKKGGG", ".KKKKGGG.", "..ZZ.LLL.", "....L..L.",
                  "...BB.BB."],
  {'K': 0x8a6a3a, 'G': 0x5aa03a, 'L': 0x6a4a2a, 'E': 0xffe040, 'B': 0x2a1a10})
m('orc', ["..GGGG...", ".GGGGGG.A", ".GEGGEG.A", ".GmWWmG.L", "MMMZZMMGL", ".MMMMMM.L", ".MMZZMM..", ".LL..LL..",
          ".BB..BB.."],
  {'G': 0x4a8a3a, 'm': 0x1a2a10, 'W': 0xf0ecd8, 'M': 0x6a6a7a, 'A': 0xc0c8d8, 'L': 0x5a3a1a, 'E': 0xff4030,
   'B': 0x2a1a10})
m('war_orc', ["..H.H.H..A", "..HHHHH.AA", ".GHEHEHG.L", ".GGmWmGG.L", "MMMMZMMMGL", "MMMMMMMM.L", "M.MZZZM..L",
              "..MMMMM...", "..LL.LL...", "..BB.BB..."],
  {'H': 0x5a5a6a, 'G': 0x4a8a3a, 'm': 0x1a2a10, 'W': 0xf0ecd8, 'M': 0x7a2a2a, 'A': 0xc0c8d8, 'L': 0x5a3a1a,
   'E': 0xff4030, 'B': 0x2a1a10})
m('orc_king', ["..Z.Z.Z...W", "..ZZZZZ...W", ".GGGGGGG..W", ".GEGGGEG..W", ".GmWGWmG..W", "RMMMZMMMRZZ", "RMMMMMMMRG.",
               "RMMZZZMMR..", "R.MMMMM.R..", "..LL.LL....", "..BB.BB...."],
  {'G': 0x4a8a3a, 'm': 0x1a2a10, 'W': 0xd8d8e8, 'M': 0x8a8a9a, 'R': 0x9a1a2a, 'L': 0x5a3a1a, 'E': 0xff4030,
   'B': 0x2a1a10})
m('ogre', ["...OOOO....", "..OOOOOO.KK", "..OEOOEO.KK", "..OOmmOO..K", ".LLOOOOLL.K", "OOLLLLLLOOK", "OO.LZZL.OO.",
           "OO.LLLL.OO.", "...LLLL....", "...OO.OO...", "..BBB.BBB.."],
  {'O': 0xb8a070, 'm': 0x3a1a0a, 'L': 0x6a4a2a, 'K': 0x5a3a1a, 'E': 0xffe040, 'B': 0x2a1a10})
m('minotaur', ["HH.....HH.A", ".HHMMMHH.AA", "..MEMEM...L", "..MMMMM...L", "..MMZMM...L", "MMMMMMMMMML", "MM.MMMMM..L",
               "MM.MZZMM...", "...MMMMM...", "...MM.MM...", "..BB...BB.."],
  {'H': 0xf0e0c0, 'M': 0x7a4a2a, 'A': 0xc0c8d8, 'L': 0x6a4a2a, 'E': 0xff3030, 'B': 0x2a1a1a})

# ------------------------------------------------------------------ the dead and the dark
m('skeleton', ["..WWWW...", ".WWWWWW..", ".WEWWEW.A", "..WkWkW.A", "...WW...A", "WWWWWWWWZ", "..WkWkW..", "...WWW...",
               "..W..W...", ".WW..WW.."],
  {'W': 0xe8e0c8, 'k': 0x3a3428, 'A': 0xc0c8d8, 'E': 0xff3030})
m('bone_thrall', ["..WWWW...", ".WWWWWW..", ".WEWWEW..", "..WkWkW..", "..RRRR..A", "WRWRRWRWA", ".RRZZRR.A",
                  ".RRRRRR..", "..W..W...", ".WW..WW.."],
  {'W': 0xe8e0c8, 'k': 0x3a3428, 'R': 0x7a1a2a, 'A': 0xc0c8d8, 'E': 0xff3030})
m('lich', ["..Z.Z.Z..G", "..ZZZZZ.GG", "..WEWEW..L", "..WkWkW..L", ".RRRRRRR.L", "RRRZZZRRWL", ".RRRZRRR.L",
           ".RRRRRRR.L", "RRRRRRRRR.", ".RR...RR.."],
  {'R': 0x2a2a5a, 'W': 0xe8e0c8, 'k': 0x2a2a2a, 'G': 0x60e0ff, 'L': 0x6a5a4a, 'E': 0x60e0ff})
m('ghost', ["..GGGG..", ".GGGGGG.", "GGEGGEGG", "GGEGGEGG", "GGGGGGGG", "GGGmmGGG", "GGGGGGGG", "GG.GG.GG", "G...G..G"],
  {'G': 0xe0e8ff, 'm': 0x4a4a8a, 'E': 0x2a2a5a})
m('ghost_god', ["...Z.Z.Z...", "...ZZZZZ...", "..GGGGGGG..", ".GGGGGGGGG.", ".GGEGGGEGG.", "GGGEGGGEGGG", "GGGGGGGGGGG",
                "GGGGmmmGGGG", "GGGGGGGGGGG", "GG.GGG.GGG.", "G...G...G.."],
  {'G': 0xc8d0ff, 'm': 0x3a3a6a, 'E': 0x60e0ff})
m('grave_wraith', ["...WWW.AA", "..WWWWW.A", ".WkEkEW.L", ".WkkkkW.L", "WWWWWWWWL", ".WWWWWW.L", ".WWWWWW.L", "..WWWWW..",
                   "...WWWW..", "....WW..."],
  {'W': 0x3a4a8a, 'k': 0x0a0a1a, 'A': 0xc0c8d8, 'L': 0x6a5a4a, 'E': 0x60e0ff})
m('shade', ["...KKK...", "..KKKKK..", ".KKEKEKK.", ".KKKKKKK.", "KKKKKKKKK", "K.KKKKK.K", "..KKKKK..", "..KKKK...",
            "...KK.K..", "....K...."],
  {'K': 0x5a3a9a, 'E': 0xe0f0ff})

# ------------------------------------------------------------------ demons and spirits
m('demon', [".H.......H.", ".HH.....HH.", "..HRRRRRH..", "..RERRRER..", "..RRmmmRR..", "RRRRRRRRRRR", "RR.RRZRR.RR",
            "RR.RRRRR.RR", "KK.RRRRR.KK", "...RR.RR...", "..KKK.KKK.."],
  {'H': 0xf0e0c0, 'R': 0xc0302a, 'm': 0x3a0a0a, 'K': 0x2a1a1a, 'E': 0xffe040})
m('lesser_demon', ["H.......H", ".H.RRR.H.", "..RRRRR..", "W.RERER.W", "WWRRRRRWW", "W.RRZRR.W", "..RRRRR..", "..R...R..",
                   ".KK...KK."],
  {'H': 0xf0e0c0, 'R': 0xa02a4a, 'W': 0x5a1030, 'K': 0x2a1a1a, 'E': 0xffe040})
m('imp', ["..R..R..Z", "..RRRR.ZZ", "W.RERE..L", "WWRRRRWRL", "W.RRRR..L", "..RRRR...", "..R..R...", ".RR..RR.."],
  {'R': 0xd0402a, 'W': 0x6a1a1a, 'L': 0x8a5a2a, 'E': 0xffe040})
m('djinn', ["...WWW...", "..WWZWW..", "..JJJJJ..", "..JEJEJ..", "..JJJJJ..", "ZJJJJJJJZ", ".JJJJJJJ.", "..JJJJJ..", "...JJJ...",
            "....JJ...", "....J...."],
  {'W': 0xf0f0f0, 'J': 0x3a6ad0, 'E': 0xfff060})
m('sprite', ["W..HH..W", "WW.SE.WW", "WWWFFWWW", ".WWFFWW.", "...FF...", "...F.F.."],
  {'W': 0xa8f0c0, 'H': 0x5ad040, 'F': 0x3aa060, 'E': 0x101010, 'S': 1})
m('sprite_god', ["WW..Z.Z..WW", "WWW.ZZZ.WWW", "WWW.HHH.WWW", ".WW.SES.WW.", "..WWSSSWW..", "...FFFFF...", "..FFZZZFF..",
                 "..FFFFFFF..", ".FFFFFFFFF.", "...S...S..."],
  {'W': 0xf0b0e0, 'H': 0xf0d070, 'F': 0xe060b0, 'E': 0x101010, 'S': 1})
m('mothling', ["W.A...A.W", "WW.AYA.WW", "WWWWYWWWW", "WEWWYWWEW", "WWW.Y.WWW", ".WW.Y.WW.", "....Y...."],
  {'W': 0xd8c8a0, 'Y': 0x5a4a3a, 'A': 0x5a4a3a, 'E': 0x7a3ab0})
m('medusa', ["N.N.N.N..", "NNNNNNNN.", ".NZZZZN..", ".NFEFEN..", "..FFFF...", "VVVZZVVF.", ".VVVVVV..", "..TTTT...",
             "...TTTT..", "..TTT.TT."],
  {'N': 0x3a9a4a, 'F': 0xa8d890, 'V': 0x6a2a8a, 'T': 0x2a7a5a, 'E': 0xffe040})
m('harpy', ["W..HHH..W", "WW.SES.WW", "WWWSSSWWW", ".WWFFFWW.", "..WFFFW..", "...FFF...", "...Z.Z...", "..ZZ.ZZ.."],
  {'W': 0x8a5a3a, 'H': 0x5a2a1a, 'F': 0xc8a070, 'E': 0x101010, 'S': 1})
m('gale_harpy', ["WW..HHH..WW", "WWW.SES.WWW", ".WWWSSSWWW.", "..WWFFFWW..", "...WFFFW...", "....FFF....", "....Z.Z....",
                 "...ZZ.ZZ..."],
  {'W': 0x6aa8e0, 'H': 0xf0f0f0, 'F': 0xe8e8f0, 'E': 0x101010, 'S': 1})

# ------------------------------------------------------------------ beasts
m('wolf', ["......H.H.", "H.....HHHH", "HH...HHEHN", ".HHHHHHHH.", ".HHHHHHH..", ".HH.HH.HH.", ".H..H..H.."],
  {'H': 0x6a6a7a, 'N': 0x101010, 'E': 0xffe040})
m('blood_hound', ["......HH..", "H....HHEHH", "HH..HHHHHN", ".HHHHZZHH.", ".HHHHHHH..", ".HH.HH.HH.", ".H..H..H.."],
  {'H': 0x9a1a24, 'N': 0x101010, 'E': 0xffe040})
m('crab', ["RR.....RR", "RRR...RRR", ".R.E.E.R.", ".RRRRRRR.", "RRRRRRRRR", ".RrrrrrR.", "R.R...R.R"],
  {'R': 0xd8402a, 'r': 0x8a2014, 'E': 0x101010})
m('scorpion', ["...TTT.....", "..T...T....", "..T....Z...", "..TT.......", "...TTTTTCC.", "..TTTTTTTEC", "...TTTTTCC.", "..L.L.L...."],
  {'T': 0xc0702a, 'C': 0xa0501a, 'L': 0x6a3a10, 'E': 0x101010})
m('temple_scorpion', ["...TTT.....", "..T...T....", "..T....Z...", "..TT.......", "...TTTTTCC.", "..TTTTTTTEC", "...TTTTTCC.", "..L.L.L...."],
  {'T': 0xd0a030, 'C': 0x2a2a34, 'L': 0x6a5010, 'E': 0xe03040})
m('snake', ["....NNN.", "...NNENT", "...NN...", ".NNNN...", "NZNNZNN.", ".NNNNN.."],
  {'N': 0xb09a30, 'T': 0xe03040, 'E': 0x101010})
m('great_snake', ["......NNN..", ".....NNENN.", ".....NNNNNT", "..NNN.NN...", ".NNZNNNN...", "NN..NNZNN..", "NZ.....NNN.",
                  "NNN..NNNZN.", ".NNNNNN...."],
  {'N': 0x3a8a3a, 'T': 0xe03040, 'E': 0xffe040})
m('spider', ["K...KK...K", ".K.KKKK.K.", "..KKKKKKE.", "KKKKRKKKKE", "..KKKKKK..", ".K.KKKK.K.", "K...KK...K"],
  {'K': 0x3a2a4a, 'R': 0xe03040, 'E': 0xe03040})
m('spiderling', ["K.KKK.K", ".KKKKE.", "KKKKKKK", ".KKKKK.", "K.K.K.K"], {'K': 0x3a2a4a, 'E': 0xe03040})
m('spider_queen', ["....Z.Z.Z..", "K...ZZZZZ..", ".K.KKKKKK.K", "..KKEKKEKK.", "KKKKKKKKKKK", "..KKKRKKK..", ".K.KRRRKK.K",
                   "K..KKRKKK..", "..K.....K.."],
  {'K': 0x4a2a5a, 'R': 0xe03040, 'E': 0xffe040})
m('cloud_serpent', [".......Z.Z.", "......MCCC.", ".....MCECCW", "..CC.MCC...", ".CCCCCC....", "CC..CCC....",
                    ".....CCC.CC", "......CCCC."],
  {'C': 0x7ab8f0, 'M': 0xf0f0ff, 'W': 0xf0f0ff, 'E': 0xffe040})
m('kraken_tentacle', ["....PP.", "...PP.P", "...PP..", "..PP...", "..PP...", "..PPP..", "...PP..", "..PPP..", ".WWPPWW",
                      "WWWWWWW"],
  {'P': 0xc04a8a, 'W': 0xa8e0f0})
m('clam_cannon', ["..PPPPP..", ".PpPpPpP.", "PPPPPPPPP", "mEmQQmEmm", "PPPPPPPPP", ".PpPpPpP.", "..PPPPP.."],
  {'P': 0xe07a9a, 'p': 0xa04060, 'm': 0x3a0a1a, 'Q': 0xfff0c0, 'E': 0xffe040})

# ------------------------------------------------------------------ slimes, stone and magic
m('green_slime', ["...GG...", "..GGGG..", ".GWGGWG.", ".GEGGEG.", "GGGGGGGG", "GGGGGGGG", ".GGGGGG."],
  {'G': 0x50c040, 'W': 0xf0fff0, 'E': 0x101010})
m('slime', ["....LL..", "...L....", "...GG...", "..GGGG..", ".GWGGWG.", ".GEGGEG.", "GGGGGGGG", ".GGGGGG."],
  {'G': 0x3ab0a0, 'L': 0x5ad040, 'W': 0xf0fff0, 'E': 0x101010})
m('slime_god', ["...Z.Z.Z...", "...ZZZZZ...", "....PPP....", "..PPPPPPP..", ".PPWPPPWPP.", ".PPEPPPEPP.", "PPPPPPPPPPP",
                "PPPPmmmPPPP", "PPPPPPPPPPP", ".PPPPPPPPP."],
  {'P': 0x7a3ac0, 'm': 0x2a0a4a, 'W': 0xf0f0ff, 'E': 0x101010})
m('cubelet', ["ZPPPPPZ", "PPPPPPP", "PPGGGPP", "PPGEGPP", "PPGGGPP", "PPPPPPP", "ZPPPPPZ"],
  {'P': 0x7a3ab0, 'G': 0x60e0ff, 'E': 0x101010})
m('beholder', [".T..T..T.", "..T.T.T..", "..PPPPP..", ".PPWWWPP.", "PPWIIIWPP", "PPWIEIWPP", "PPPWWWPPP", ".PPmmmPP.",
               "..PWPWP.."],
  {'T': 0x9a4ab0, 'P': 0x7a2a9a, 'W': 0xf0f0f0, 'I': 0xe03040, 'm': 0x2a0a2a, 'E': 0x101010})
m('gazer', ["..P.P.P..", ".PPPPPPP.", "PPWWWWWPP", "PWWIIIWWP", "PWWIEIWWP", "PWWIIIWWP", "PPWWWWWPP", ".PPPPPPP.",
            "..P.P.P.."],
  {'P': 0x7a2a9a, 'W': 0xf0f0f0, 'I': 0x50d050, 'E': 0x101010})
m('golem', ["...RRRR...", "..RRRRRR..", "..RERRER..", "RRRRRRRRRR", "RRRRGGRRRR", "RR.RGGR.RR", "RR.RRRR.RR", "...RRRR...",
            "..RR..RR..", "..RR..RR.."],
  {'R': 0x8a8a9a, 'G': 0x60e0ff, 'E': 0x60e0ff})
m('thunder_golem', ["...RRRRR...", "..RRRRRRR..", "..RRERERR..", "RRRRRRRRRRR", "RRRYRRRYRRR", "RR.RRYRR.RR", "RR.RYRRR.RR",
                    "YY.RRRRR.YY", "...RR.RR...", "..RRR.RRR.."],
  {'R': 0x3a3a5a, 'Y': 0xf0e040, 'E': 0x80e0ff})
m('ent', ["..LLLLLL..", ".LLLLLLLL.", "LLLLLLLLLL", ".LLLLLLLL.", "...TTTT...", "..TETTET..", "..TTmmTT..", "T.TTTTTT.T",
          "TTTTTTTTTT", "..TTTTTT..", ".TT.TT.TT."],
  {'L': 0x3a8a3a, 'T': 0x6a4a2a, 'm': 0x2a1a0a, 'E': 0xffe040})

# ------------------------------------------------------------------ dungeon and seasonal minions
m('mimic', [".CCCCCCC.", "CCCCCCCCC", "ZEZZZZZEZ", "WmWmWmWmW", "mmmTTmmmm", "WmWmWmWmW", "ZCCCZCCCZ", "CCCCCCCCC"],
  {'C': 0x9a3a1a, 'm': 0x1a0a0a, 'T': 0xe04060, 'W': 0xf0f0e0, 'E': 0xff3030})
m('ice_wolf', ["..I.I.H.H.", "H.IIIIHHHH", "HH.HHHHEHN", ".HHHHHHHH.", ".HHHHHHH..", ".HH.HH.HH.", ".H..H..H.."],
  {'H': 0xc8e0f0, 'I': 0x80d0ff, 'N': 0x2a3a5a, 'E': 0x40a0ff})
m('gore_spawn', ["H......H", ".HRRRRH.", "RRERRERR", "RRRmmRRR", "RRRRRRRR", ".RR..RR.", "KK....KK"],
  {'H': 0xf0e0c0, 'R': 0x9a1a24, 'm': 0x3a0a0a, 'K': 0x2a1a1a, 'E': 0xffe040})
m('jack_lantern', ["....LL...", "...L.....", ".OOOOOOO.", "OOGOOOGOO", "OGGOOOGGO", "OOOOGOOOO", "OGOGOGOGO", ".OOOOOOO."],
  {'O': 0xe07a20, 'G': 0xffe040, 'L': 0x3a7a2a})
m('snowling', ["..KKKK..", ".KKZZKK.", "..WWWW..", ".WEWWEW.", ".WWWWOO.", "RRRRRRR.", "WWWWWWWR", "WWWWWWW.", ".WWWWW.."],
  {'W': 0xeef4ff, 'K': 0x2a2a34, 'R': 0xc02a2a, 'O': 0xf08030, 'E': 0x101010})
m('abyss_spawn', ["..VVVV..", ".VVVVVV.", "VVIIIIVV", "VVIEEIVV", "VVIIIIVV", ".VVVVVV.", "V.V..V.V", "V..VV..V"],
  {'V': 0x3a1a5a, 'I': 0xc040ff, 'E': 0x101010})
m('drowned_soul', ["..GGGG..", ".GGGGGG.", "GGEGGEGG", "GGGGGGGG", "GLGmmGLG", "GGGGGGGG", "GLGGGLGG", "G.GG.GG.", "...G..G."],
  {'G': 0x7ad8c0, 'L': 0x2a8a4a, 'm': 0x2a5a5a, 'E': 0x0a3a3a})
m('glimmer_mote', ["..Z..", ".ZWZ.", "ZWWWZ", ".ZWZ.", "..Z.."], {'W': 0xfff8d0})

# ------------------------------------------------------------------ pets (a size smaller than a hero; each species, then
# its two adult forms)
m('pet_pup', ["......D.D", "D.....DDD", ".DDDDDDEN", ".DDDDZDD.", ".DDDDDD..", ".D.D.D.D."],
  {'D': 0xc8964a, 'N': 0x2a1a10, 'E': 0x101010})
m('pet_pup_a', ["......D.D", "D....DDDD", "DD.MMDDEN", ".DMMMZDD.", ".DMMMDDD.", ".D.D.D.D."],
  {'D': 0xd8a85a, 'M': 0x5a7ab0, 'N': 0x2a1a10, 'E': 0x101010})
m('pet_pup_b', ["....D.D.D", "D...DDDD.", "DD..DDDEN", ".DDDDDDD.", "DDDDDDD..", ".D.D.D.D."],
  {'D': 0x34303e, 'N': 0x101010, 'E': 0xff3030})
m('pet_slime', ["..GG..", ".GGGG.", "GWGGWG", "GEGGEG", "GGGGGG", ".GGGG."], {'G': 0x4a8ae0, 'W': 0xf0f8ff, 'E': 0x101010})
m('pet_slime_a', ["Z.Z.Z.", "ZZZZZ.", ".GGGG.", "GWGGWG", "GEGGEG", "GGGGGG", ".GGGG."],
  {'G': 0xe060a0, 'W': 0xfff0f8, 'E': 0x101010})
m('pet_slime_b', [".G..G.", "..GG..", ".GGGG.", "GWGGWG", "GEGGEG", "GGGGGG", "G.GG.G"], {'G': 0x60c030, 'W': 0xf0fff0, 'E': 0x101010})
m('pet_owl', ["O....O", ".OOOO.", "OYEYEO", "OOKKOO", "OFFFFO", ".FFFF.", "..Z.Z."],
  {'O': 0x7a5a3a, 'Y': 0xf0d060, 'K': 0xe08a20, 'F': 0xd8c098, 'E': 0x101010})
m('pet_owl_a', ["OZ..ZO", ".OOOO.", "OYEYEO", "OOKKOO", "OFFFFO", ".FFFF.", "..Z.Z."],
  {'O': 0xeef2fa, 'Y': 0x80c8ff, 'K': 0xe0b040, 'F': 0xc8d0e0, 'E': 0x101010})
m('pet_owl_b', ["OO..OO", ".OOOO.", "OYEYEO", "OOKKOO", "OFFFFO", ".FFFF.", "..Z.Z."],
  {'O': 0x2a2434, 'Y': 0xff4030, 'K': 0x8a6a3a, 'F': 0x5a4a6a, 'E': 0x101010})
m('pet_drake', ["......RR.", "W.....RER", "WW..RRRR.", ".WRRRRR..", "RRRRRRR..", ".R.R.R..."],
  {'R': 0xd8582a, 'W': 0xf0a040, 'E': 0xffe040})
m('pet_drake_a', [".....Z.Z.", "W.....RRR", "WW...RRER", ".WWRRRRR.", "RRRRRRR..", ".R.R.R..."],
  {'R': 0xc0302a, 'W': 0xffb040, 'E': 0xffe040})
m('pet_drake_b', ["....R.RR.", "W..R..RER", "WW.RRRRR.", ".WRRRRR..", "RRRRRRR..", ".R.R.R..."],
  {'R': 0x3a2a4a, 'W': 0x7a4ab0, 'E': 0xc070ff})
m('pet_wisp', ["..C..", ".CCC.", "CCCCC", "CECEC", "CCCCC", ".CCC.", "..C.."], {'C': 0x50c0f0, 'E': 0x0a2a4a})
m('pet_wisp_a', ["Z.C.Z", ".CCC.", "CCCCC", "CECEC", "CCCCC", ".CCC.", "..C.."], {'C': 0xa050e0, 'E': 0x1a0a2a})
m('pet_wisp_b', [".C.C.", "CCCCC", "CCZCC", "CECEC", "CCCCC", ".CCC.", "..C.."], {'C': 0x3a70e0, 'E': 0x0a0a2a})
m('pet_golem', ["..RRR..", ".RERER.", "RRRRRRR", "R.RGR.R", "R.RRR.R", "..R.R..", ".RR.RR."],
  {'R': 0x8a8a7a, 'G': 0x60e0ff, 'E': 0x60e0ff})
m('pet_golem_a', ["...C...", "..RRR..", ".RERER.", "RRRRRRR", "R.RCR.R", "R.RRR.R", "..R.R..", ".RR.RR."],
  {'R': 0x9ab8d8, 'C': 0x80f0ff, 'E': 0x2a4a8a})
m('pet_golem_b', [".L..L..", "..RRR..", ".RERER.", "LRRRRRL", "R.RLR.R", "R.RRR.R", "..R.R..", ".RR.RR."],
  {'R': 0x6a6a4a, 'L': 0x4a9a3a, 'E': 0xffe040})

# ------------------------------------------------------------------ the Nexus's keepers (a hero's size)
m('merchant', ["...HH...", "..HHHH..", ".HHHHHH.", ".HSESEH.", "HHHZZHHS", ".HHHHHZZ", ".HHHHHZZ", ".HHHHHH.", "..B..B.."],
  {'H': 0x2a7a4a, 'E': 0x101010, 'S': 1, 'B': 0x2a1a10})
m('keysmith', ["..KKKK..", ".KKKKKK.", "..SESE.Z", "..SSSS.Z", "AAAAAASZ", ".AMMMMAZ", ".AMMMMZZ", "..B..B.."],
  {'K': 0x2a4a8a, 'A': 0x3a5aa0, 'M': 0x8a5a2a, 'E': 0x101010, 'S': 1, 'B': 0x2a1a10})
m('famekeeper', ["..Z.Z.Z..", "..ZZZZZ..", "..SESE...", "..SSSS.QQ", "OOOYYOSQQ", ".OOYYOOQ.", ".OOOOOO..", "..B..B..."],
  {'O': 0xd06010, 'Y': 0xf0e8d8, 'Q': 0xffe070, 'E': 0x101010, 'S': 1, 'B': 0x2a1a10})

# ------------------------------------------------------------------ minions that used to borrow another's drawing
m('tide_spawn', ["..WW....", ".WWWW.W.", "..TTTTW.", ".TTTTTT.", "TTETTETT", "TTTTTTTT", "TTTmmTTT", ".T.TT.T."],
  {'T': 0x3a8ad0, 'W': 0xe0f8ff, 'm': 0x1a4a7a, 'E': 0x0a2a4a})
m('gear_drone', ["...ZZ...", ".Z.ZZ.Z.", "..GGGG..", "ZGGEEGGZ", "ZGGEEGGZ", "..GGGG..", ".Z.ZZ.Z.", "...ZZ..."],
  {'G': 0x8a7050, 'E': 0x60e0ff})
m('void_wisp', ["...V...", "..VVV.V", ".VVVVV.", "VVEVEVV", "VVVVVVV", ".VVVVV.", "..VVV..", "...V..."],
  {'V': 0xa030e0, 'E': 0xfff0ff})
m('storm_wisp', ["..CCC..", ".CCCCC.", "CCECECC", "CCCCCCC", ".CYCYC.", "..Y.Y..", ".Y...Y."],
  {'C': 0xc8d0e0, 'Y': 0xfff060, 'E': 0x2a2a5a})
m('cinder_imp', ["..F..F..Z", "..RRRR.ZZ", "W.RERE..L", "WWRRRRWRL", "W.RRRR..L", "..RFFR...", "..R..R...", ".RR..RR.."],
  {'R': 0xff7020, 'F': 0xffd040, 'W': 0x8a2a10, 'L': 0x5a3a1a, 'E': 0x2a0a00})
m('ash_fiend', ["H.......H", ".H.RRR.H.", "..RRRRR..", "W.RERER.W", "WWRRRRRWW", "W.RCRCR.W", "..RRCRR..", "..R...R..",
                ".KK...KK."],
  {'H': 0x2a2a2a, 'R': 0x5a5050, 'C': 0xff6020, 'W': 0x3a2a2a, 'K': 0x1a1a1a, 'E': 0xff6020})
m('blood_acolyte', ["...RR....", "..RRRR...", ".RRRRRR..", ".RWEWER..", ".RRWWRR.Z", "RRRZZRRSQ", ".RRZZRR..", ".RRRRRR..",
                    "RRRRRRRR.", ".BB..BB.."],
  {'R': 0x3a1a2a, 'W': 0xf0e8d8, 'Q': 0xd02030, 'E': 0xff4040, 'S': 1, 'B': 0x1a1010})
m('crypt_archer', ["..HHHH..L", ".HHHHHH.L", ".HWEWEH.L", "..WkWkW.L", "...WW...L", "WWWWWWWWL", "..WkWkW.L", "...WWW..L",
                   "..W..W...", ".WW..WW.."],
  {'H': 0x2a4a3a, 'W': 0xe8e0c8, 'k': 0x3a3428, 'L': 0x8a5a2a, 'E': 0x60ff80})
m('crown_knight', ["..ZRRZ..A", "..HHHH.AA", ".HHHHHH.L", ".HEhEhH.L", "ZTTZZTTSL", ".TTZZTT.L", ".TTTTTT.L", ".GG..GG..",
                   ".BB..BB.."],
  {'R': 0x9aff7a, 'H': 0xc8e0c0, 'h': 0x6a8a6a, 'T': 0x3a8a3a, 'G': 0x8aa08a, 'A': 0xc0e8c0, 'L': 0x5a6a4a,
   'E': 0x9aff7a, 'S': 1, 'B': 0x2a3a2a})

NAMES = sorted(D)
TONES = '0123456789!#$%&*+-:;<=>?@^~'


def polish(g, pal):
    """heroes_polished.polish, for one frame, with single-character tone names however many colours there are."""
    count = {}
    for r in g:
        for ch in r: count[ch] = count.get(ch, 0) + 1
    free = iter(c for c in TONES if c not in pal)
    tones, plan = {}, []
    for base in [k for k in pal if k.isupper() and k not in 'SEB' and count.get(k, 0) >= hp.MIN_PIXELS]:
        lt = next(free); tones[lt] = (base, hp.LIGHT)
        dark = base.lower() if base.lower() in pal else None
        if not dark:
            dark = next(free); tones[dark] = (base, -hp.DARK)
        plan.append((base, lt, dark))
    c = Canvas(len(g[0]), len(g))
    c.g = [list(r) for r in g]
    for base, lt, dark in plan:
        c.shade(base, lt, dark)
    return [c.rows()], tones


def build(name):
    """(the six frames, the palette): idle, a breath, two steps, then the attack's crouch and lunge."""
    rows, pal = D[name]
    w = max(len(r) for r in rows)
    assert all(len(r) == w for r in rows), (name, [len(r) for r in rows])
    pal = dict(pal)
    if pal.get('S') == 1: pal['S'] = hp.SKIN
    pal.setdefault('Z', Z)
    # a blank row on top (room to breathe and stretch) and a column either side (room to lean and lunge)
    g = ['.' * (w + 2)] + ['.' + r + '.' for r in rows]
    (shaded,), tones = polish(g, pal)
    pal = hp.palette(pal, tones)
    from animate import lift, lean, squash, stretch

    def shift(r, dx):
        return ['.' * dx + x[:-dx] if dx > 0 else x[-dx:] + '.' * -dx for x in r]
    f = [shaded, lift(shaded), lean(shaded, 1), lift(lean(shaded, -1)), squash(shaded), shift(stretch(shaded), 1)]
    return f, pal


def designs():
    """For build.py: (name, fn(t, pose) -> Canvas, palette, scale)."""
    out = []
    for n in NAMES:
        frames, pal = build(n)

        def fn(t, pose, frames=frames):
            r = frames[{'idle': 0, 'move': 2, 'attack': 4}[pose] + t]
            c = Canvas(len(r[0]), len(r))
            c.g = [list(x) for x in r]
            return c
        out.append((n, fn, pal, SCALE))
    return out


if __name__ == '__main__':
    from canvas import preview
    import heroes_gilded
    hero = heroes_gilded.hp.build()['knight']
    out = [('(knight)', hero[0][:1], hp.palette(hero[2], hero[1]))]
    for n in NAMES:
        f, p = build(n)
        out.append((n, [f[0]], p))
    preview(out, sys.argv[1] if len(sys.argv) > 1 else '/tmp/gilded_monsters.png', SCALE)
