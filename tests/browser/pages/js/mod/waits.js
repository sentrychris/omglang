L("waits 1");
await new Promise(d => setTimeout(d, 1500));       // longer than what modules.html does until it wants this one
L("waits 2");
export const v = 5;
