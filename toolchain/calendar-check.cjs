// Run with Node and MINDER_PLAYWRIGHT pointing to an installed Playwright package.
const {chromium}=require(process.env.MINDER_PLAYWRIGHT||'/home/deck/SketchBook/Projects/AstraMoode/AstraCamillaGui/node_modules/playwright');
const assert=require('node:assert/strict');
(async()=>{
 const browser=await chromium.launch({executablePath:process.env.MINDER_CHROMIUM||'/home/deck/.cache/ms-playwright/chromium-1243/chrome-linux64/chrome',headless:true,args:['--no-sandbox']});
 const page=await browser.newPage({viewport:{width:412,height:892}});const errors=[];page.on('pageerror',e=>errors.push(e.message));
 const url=process.env.MINDER_URL||'http://127.0.0.1:8180';
 async function semantics(){await page.waitForSelector('flutter-view',{timeout:60000});await page.locator('flt-semantics-placeholder').evaluate(e=>e.click()).catch(()=>{});await page.getByRole('textbox').waitFor({timeout:30000});}
 async function button(name){await page.getByRole('button',{name,exact:true}).last().click();}
 await page.goto(url);await semantics();
 await page.getByRole('textbox').click();await page.keyboard.type('Call the plumber on Thursday at 10.',{delay:20});await page.waitForTimeout(300);await page.getByRole('button',{name:'Send',exact:true}).click();
 await page.getByRole('button',{name:'Confirm',exact:true}).waitFor();await button('Confirm');
 await page.waitForFunction(async()=>{const es=await fetch('/v1/chat').then(r=>r.json());return es.some(e=>e.kind==='result');},null,{timeout:30000});
 await button('Calendar');
 // The calendar opens at today; the fixture item is fixed on 12 November 2026.
 await page.getByRole('button',{name:'Previous month',exact:true}).waitFor({timeout:30000});
 for(let n=0;n<24&&!(await page.getByRole('button',{name:/NOV 12, 1 item/}).count());n++){await button('Previous month');await page.waitForTimeout(300);}
 await page.getByRole('button',{name:/NOV 12, 1 item/}).waitFor({timeout:30000});
 await page.getByRole('button',{name:/NOV 12, 1 item/}).click();
 await page.getByRole('group',{name:/Call plumber/}).waitFor({timeout:10000});
 await button('Details');await page.getByRole('group',{name:/Call plumber[\s\S]*Type[\s\S]*Task/}).waitFor();
 await button('Hide details');await page.getByRole('group',{name:/Call plumber[\s\S]*Type[\s\S]*Task/}).waitFor({state:'detached'});
 await page.screenshot({path:'docs/evidence/local-calendar.png'});
 // Week: the item's week, one button per day; a day opens the day view.
 await button('Week');
 await page.getByRole('button',{name:/^Thursday 12 Nov, 1 item, Call plumber$/}).waitFor({timeout:10000});
 await page.screenshot({path:'docs/evidence/local-calendar-week.png'});
 await page.getByRole('button',{name:/^Thursday 12 Nov, 1 item, Call plumber$/}).click();
 // Day: the item is a button at its time; it opens the agenda card in a sheet.
 const block=page.getByRole('button',{name:/^Due 10:00, Call plumber$/});
 await block.waitFor({timeout:10000});
 await page.screenshot({path:'docs/evidence/local-calendar-day.png'});
 await block.click();
 await page.getByRole('button',{name:'Hide details',exact:true}).waitFor({timeout:10000});
 await page.keyboard.press('Escape');
 await page.getByRole('button',{name:'Hide details',exact:true}).waitFor({state:'detached'});
 await button('Next day');
 await block.waitFor({state:'detached'});
 // A right swipe on the grid goes back to the item's day.
 const box=await page.locator('flutter-view').boundingBox();
 const y=box.y+box.height*0.7;
 await page.mouse.move(box.x+box.width*0.3,y);await page.mouse.down();
 for(let i=1;i<=10;i++){await page.mouse.move(box.x+box.width*(0.3+0.04*i),y);await page.waitForTimeout(16);}
 await page.mouse.up();
 await block.waitFor({timeout:10000});
 await button('Month');
 await page.getByRole('button',{name:/NOV 12, 1 item/}).waitFor({timeout:10000});
 await button('Chat');await page.getByRole('textbox').waitFor();
 assert.deepEqual(errors,[]);console.log('PASS: confirmed item shows on its day, expands typed details and collapses; week opens its day; the day block opens its card; Next day and a right swipe move between days; the back button returns to chat.');
 await browser.close();
})().catch(e=>{console.error(e);process.exit(1);});
