import {initializeApp} from 'https://www.gstatic.com/firebasejs/11.10.0/firebase-app.js';
const app=initializeApp({apiKey:'AIzaSyB4UpENASUNdnaHoXlvQK2y4twpYL9SOh0',authDomain:'graph-builder-9000e.firebaseapp.com',projectId:'graph-builder-9000e',storageBucket:'graph-builder-9000e.firebasestorage.app',messagingSenderId:'725223366595',appId:'1:725223366595:web:b704f1ad317987bb13a776',measurementId:'G-5TKESC5T3E'});
const box=document.querySelector('#metrics');
box.onchange=async()=>{const m=await import('https://www.gstatic.com/firebasejs/11.10.0/firebase-analytics.js');if(await m.isSupported() && (box.checked||window.analyticsStarted)){m.setAnalyticsCollectionEnabled(m.getAnalytics(app),box.checked);window.analyticsStarted=true}};
