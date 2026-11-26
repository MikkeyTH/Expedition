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
assert.equal(run("$('mini').hidden"), true);
assert.equal(run("$('classes').hidden"), false);
run("$('ranger').onclick();$('confirm').onclick()");
assert.equal(run('profile.heroClass'), 1);
assert.equal(run("$('classes').hidden"), true);
run("$('surface').onclick();gather('wood');gather('wood')");
assert.equal(run('profile.wood'), 2);
run("$('surface').onclick()");
run("C.onclick({clientX:85,clientY:32})");
assert.equal(run("$('building-name').textContent"), 'Кузница');
run("$('close').onclick();C.onclick({clientX:275,clientY:32})");
assert.equal(run("$('building-name').textContent"), 'Дом');
run("$('close').onclick();C.onclick({clientX:180,clientY:14})");
page.flush();
assert.equal(run('base'), false);
assert.equal(run("$('mini').hidden"), false);
run("enemies=[];loot=[];tiles=new Set(['2,2','3,2','4,2','5,2']);seen=new Set(tiles);draw()");
run("C.onclick({clientX:99,clientY:45})");
page.flush();
assert.equal(run('p.x'), 5);
run("p={x:2,y:2};enemies=[{x:5,y:2,type:2,hp:20,damage:3}];travel({x:5,y:2})");
assert.equal(run('p.x'), 2);
assert.equal(run('effects[0].style'), 1);
assert.equal(run('effects[1].incoming'), true);
run('p={x:5,y:2};enemies=[];effects=[];lockedUntil=0');
assert.equal(run("legal(p,6,3)"), false);
assert.equal(run("pathTo({x:2,y:2},{x:7,y:2},(a,b)=>b.x>=0&&b.x<10&&b.y>=0&&b.y<10).every(q=>q.y===2)"),true);
run("$('bag').onclick();$('potion-slot').onclick();$('drop-item').onclick()");
assert.equal(run('potions'),1);
assert.equal(run("ground['5,2'][0]"),1);
run("$('bag').onclick();$('knife-slot').onclick();$('throw-item').onclick();C.onclick({clientX:63,clientY:45})");
assert.equal(run('knives'),1);
assert.equal(run("ground['3,2'][1]"),1);
run('lockedUntil=0;effects=[]');
run("pending.gold=9;hp=16;save()");
page = open();
assert.equal(run('base'), false);
assert.equal(run('profile.heroClass'), 1);
assert.equal(run('hp'), 16);
assert.equal(run("ground['3,2'][1]"),1);
assert.equal(run('p.x'), 5);
run("$('evac').onclick();$('evac').onclick()");
assert.equal(run('profile.gold'), 9);
page = open();
run("$('resume').onclick()");
assert.equal(run('base'), false);
assert.equal(run('tiles.size'), 4);
assert.equal(run('pending.gold'), 0);
run('home(true);start();pending.gold=5;home(false)');
assert.equal(run('profile.gold'), 9);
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
console.log('PASS web: scaled map tap, route, mini-map, reload, evacuation, death, offline queue and no duplicate output');
