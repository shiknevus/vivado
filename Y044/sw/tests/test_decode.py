"""Offline format and chronology tests against ModelSim tb_control evidence."""
from pathlib import Path
import tempfile
import sys
import unittest

ROOT=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/"sw"))
from decode_capture import load_dump, decode, nominal

class Capture(unittest.TestCase):
    def setUp(self):
        self.image=load_dump(ROOT/"reports"/"modelsim"/"fault_dump.hex")

    def test_fixture(self):
        snapshot,samples=decode(self.image)
        self.assertEqual(snapshot["snapshot"]["fault_hex"],"00000008")
        self.assertEqual(snapshot["snapshot"]["nominal_command_V"],120000)
        self.assertEqual(snapshot["live"]["commanded_modules"],[])
        self.assertEqual([s["ram_index"] for s in samples],list(range(66)))
        self.assertEqual([s["relative_to_last_us"] for s in samples],list(range(-65,1)))

    def test_full_ring(self):
        for i in range(512):
            self.image[0x800+4*i]=(i<<16)|(511-i)
        for head in (0,1,167,510,511):
            self.image[0xb0]=0x82000000|head
            _,samples=decode(self.image)
            self.assertEqual([s["ram_index"] for s in samples],list(range(head,512))+list(range(head)))
            for i,s in enumerate(samples):
                k=(head+i)%512
                self.assertEqual(s["voltage_V"],round(k*150000/65536,3))
                self.assertEqual(s["current_A"],round((511-k)*500/65536,4))
                self.assertEqual(s["relative_to_last_us"],i-511)

    def test_empty_ring_ignores_stale_ram(self):
        self.image[0xb0]=0x80000000
        self.assertEqual(decode(self.image)[1],[])

    def test_inconsistent(self):
        for address,value in [(0,0),(4,2),(0xb0,0),(0xb0,0x82010000),(0xb0,0x80010002),
                              (0xb0,0x80010201),(0x11c,256),(0x14c,0x80000000),(0x800,None)]:
            with self.subTest(offset=address,word=value),self.assertRaises(ValueError):
                decode({**self.image,address:value})

    def test_module_order(self):
        for index in range(168):
            for n in range(6):
                self.image[0x108+4*n]=((1<<index)>>(32*n))&0xffffffff
            snap=decode(self.image)[0]["snapshot"]
            self.assertEqual(snap["commanded_modules"],[index+1])
            self.assertEqual(snap["nominal_command_V"],200 if index in (0,83,84,167) else
                             500 if index in (1,82,85,166) else 1000)
        self.assertEqual(nominal(range(1,169)),162800)

    def test_parsing(self):
        with tempfile.TemporaryDirectory() as d:
            p=Path(d)/"dump.hex"
            p.write_text("000 0x59303434 # device ID\n800 xxxxxxxx\n804 0xzzzzffff\n",encoding="utf-8-sig")
            self.assertEqual(load_dump(p),{0:0x59303434,0x800:None,0x804:None})
            for s in ("0 0\n0 1","0 zzzzzzzz","1000 0","fff 0","8 -1","800 xnothex",
                      "800 0x123456789","800 zz00000zz","805 1","800 0x","0 0 ff"):
                p.write_text(s,encoding="utf8")
                with self.subTest(data=s),self.assertRaises(ValueError):
                    load_dump(p)

def run():
    suite=unittest.defaultTestLoader.loadTestsFromTestCase(Capture)
    result=unittest.TestResult()
    suite.run(result)
    if not result.wasSuccessful():
        raise RuntimeError(result.failures+result.errors)
    return f"PASS {result.testsRun} decoder tests, 168 module indices and five full buffer offsets"

if __name__=="__main__":
    print(run())
