const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const {join} = require('node:path');

const html = fs.readFileSync(join(__dirname, '../index.html'), 'utf8');
const script = html.split('<script>')[1].split('</script>')[0];
const saves = new Map();
let now = 10_000;
function open() {
  const elements = new Map();
  const canvas = {fillRect() {}, fillText() {}};
  const callbacks = new Map();
  let nextTimer = 0;
  const context = vm.createContext({
    document: {
      getElementById(id) {
        if (!elements.has(id)) elements.set(id, {
          width: id === 'mini' ? 108 : 480,
          height: id === 'mini' ? 84 : 352,
          getContext: () => canvas,
          getBoundingClientRect: () => ({left: 0, top: 0, width: 360, height: 264}),
        });
        return elements.get(id);
      },
      querySelector() { return this.getElementById('map'); },
    },
    localStorage: {getItem: key => saves.get(key), setItem: (key, value) => saves.set(key, value)},
    Date: {now: () => now},
    performance: {now: () => now},
    addEventListener() {},
    requestAnimationFrame() {},
    setInterval() {},
    setTimeout(callback) { callbacks.set(++nextTimer, callback); return nextTimer; },
    clearTimeout: id => callbacks.delete(id),
  });
  const evaluate = code => vm.runInContext(code, context);
  evaluate(script);
  return {evaluate, flush() {
    while (callbacks.size) {
      const [id, f] = callbacks.entries().next().value;
      callbacks.delete(id);
      now += 115;
      f();
    }
  }};
}

let page = open();
const run = src => page.evaluate(src);
assert.match(run("$('stats').textContent"), /HP 28\/28/);
assert.ok(!html.includes('id="mini"'));
assert.equal(run("$('menu').hidden"),false);
run("$('menu-play').onclick()");
assert.equal(run("$('classes').hidden"), false);
run("$('alchemist').onclick()");
assert.match(run("$('class-bonus').textContent"), /зелья/);
assert.equal(run('classIds.length'),6);
run("$('ranger').onclick();$('confirm').onclick()");
assert.equal(run('profile.heroClass'), 1);
assert.equal(run("$('classes').hidden"), true);
assert.equal(run('Object.keys(profile.plots).length'),0);
assert.equal(run('profile.timberAt'),0);
run("$('build-mode').onclick(); C.onclick({clientX:106,clientY:106})");
assert.equal(run("$('building-name').textContent"), 'Что построить?');
run("$('build-0').onclick()");
assert.equal(run("profile.plots['4,4']"),0);
now+=55_000;
run('settleTown();settleTown()');
assert.equal(run('profile.wood'),1);
run("C.onclick({clientX:180,clientY:14})");
page.flush();
assert.equal(run('base'), false);
assert.ok(!html.includes('id="evac"'));
run("enemies=[];loot=[];tiles=new Set(['2,2','3,2','4,2','5,2']);seen=new Set(tiles);draw()");
run("C.onclick({clientX:(5.5-ox)*cell*.75,clientY:(2.5-oy)*cell*.75})");
page.flush();
assert.equal(run('p.x'), 5);
run("p={x:2,y:2};enemies=[{x:5,y:2,type:1,hp:20,damage:3}];travel({x:5,y:2})");
assert.equal(run('p.x'), 2);
assert.equal(run('effects[0].style'), 1);
assert.equal(run('effects[1].incoming'), true);
run('p={x:5,y:2};enemies=[];effects=[];lockedUntil=0');
assert.equal(run("legal(p,6,3)"), false);
assert.equal(run("pathTo({x:2,y:2},{x:7,y:2},(a,b)=>b.x>=0&&b.x<10&&b.y>=0&&b.y<10).every(q=>q.y===2)"),true);
run("$('bag').onclick();$('potion-slot').onclick();$('drop-item').onclick()");
assert.equal(run('potions'),1);
assert.equal(run("ground['5,2'][0]"),1);
run("$('bag').onclick();$('knife-slot').onclick();$('throw-item').onclick();C.onclick({clientX:(3.5-ox)*cell*.75,clientY:(2.5-oy)*cell*.75})");
assert.equal(run('knives'),1);
assert.equal(run("ground['3,2'][1]"),1);
run('lockedUntil=0;effects=[];doors={"4,2":false};p={x:3,y:2};enemies=[];travel({x:5,y:2})');
assert.equal(run("doors['4,2']"),true);
assert.equal(run("$('continue-path').hidden"),false);
run("$('continue-path').onclick()");
page.flush();
assert.equal(run('p.x'),5);
run("gear=[1,1];$('bag').onclick();$('blade-slot').onclick();$('use-item').onclick()");
assert.equal(run('worn[0]'),true);
run("profile.level=2;$('bag').onclick();$('stats-tab').onclick();$('perk-0').onclick();$('pack-close').onclick()");
assert.equal(run('profile.perks[0]'),1);
run("C.onpointerdown({pointerId:1,clientX:100,clientY:100});C.onpointerdown({pointerId:2,clientX:160,clientY:100});C.onpointermove({pointerId:2,clientX:200,clientY:100})");
assert.ok(run('cell')>24);
run("zoomAt(84,{x:200,y:100}); zoomAt(4,{x:200,y:100})");
assert.equal(run('cell'),4);
run('cameraTo(-23,-17)');
assert.equal(run('ox'),-23);
run('C.onpointerup({pointerId:2});C.onpointerup({pointerId:1})');
run("enemies=[{x:2,y:2,type:2,hp:9,damage:2}];effects=[];turn()");
assert.equal(run('effects.some(e=>e.style===2)'),false);
run('enemies=[]');
run("pending.gold=9;hp=16;save()");
page = open();
assert.equal(run('base'), false);
assert.equal(run('profile.heroClass'), 1);
assert.equal(run('hp'), 16);
assert.equal(run('worn[0]'),true);
assert.equal(run('p.x'), 5);
run("p={...stairs};interact()");
assert.equal(run('depth'),2);
assert.equal(run("floors[1].ground['3,2'][1]"),1);
run("save()");
page=open();
assert.equal(run('depth'),2);
run("p={x:2,y:2};interact()");
assert.equal(run('depth'),1);
assert.equal(run('p.x'),24);
assert.equal(run("ground['3,2'][1]"),1);
run("p={x:2,y:2};interact()");
assert.equal(run('base'),true);
assert.equal(run('profile.gold'), 9);
assert.equal(run('profile.equipment[0]'),true);
page = open();
run("$('menu-play').onclick();$('resume').onclick()");
assert.equal(run('base'), false);
assert.equal(run('tiles.size'), 4);
assert.equal(run('pending.gold'), 0);
run('home(true);start();pending.gold=5;home(false)');
assert.equal(run('profile.gold'), 9);
assert.equal(run('profile.perks[0]'),1);
run("profile.level=5;profile.perks=[2,0,0,0,0,0,0,0,0];$('perk-3').onclick();$('perk-6').onclick()");
assert.equal(run('profile.perks[3]'),1);
assert.equal(run('profile.perks[6]'),1);
run("profile.wood=20;profile.stone=20;order('workshop',{wood:5,stone:5},30)");
assert.equal(run('profile.wood'), 15);
now += 31_000;
page = open();
assert.equal(run('profile.workshop'), true);
assert.equal(run('profile.job'), null);
run("order('quarry',{wood:8,gold:5},45)");
now += 46_000;
page = open();
now += 120_000;
run('settleTown();settleTown()');
assert.equal(run('profile.stone'), 17);
page = open();
assert.equal(run('profile.stone'), 17);
run("start();gear=[1,1];pending.gold=5;hp=1;enemies=[{x:3,y:2,type:0,hp:8,damage:99}]");
run("lockedUntil=performance.now()+500;$('bag').onclick();$('pack-tab').onclick();$('return-scroll').onclick()");
assert.equal(run('base'),true);
assert.equal(run('profile.gold'),9);
assert.equal(run('effects.length'),0);
run('start(true)');
assert.equal(run('scroll'),0);
assert.equal(run('gear[0]'),1);
run('home(true);start()');
assert.equal(run('gear[1]'),1);
saves.set('expedition-web-v2','bad json');
page=open();
assert.equal(run('base'),false);
assert.equal(run('gear[1]'),1);
console.log('PASS web: scaled taps, route, saved floors, ascent, perks after death, zoom and town queue');
