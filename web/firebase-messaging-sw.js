importScripts("https://www.gstatic.com/firebasejs/10.13.2/firebase-app-compat.js");
importScripts("https://www.gstatic.com/firebasejs/10.13.2/firebase-messaging-compat.js");

firebase.initializeApp({
  apiKey: "AIzaSyA9Tg8yA5FydQSmy126gd4_GzjW-jH_MW8",
  authDomain: "inventa-polines.firebaseapp.com",
  projectId: "inventa-polines",
  storageBucket: "inventa-polines.firebasestorage.app",
  messagingSenderId: "683117443749",
  appId: "1:683117443749:web:00c57aa2959abcda336b4c"
});

const messaging = firebase.messaging();

messaging.onBackgroundMessage(function (payload) {
  const title = (payload.notification && payload.notification.title) || "INVENTA";
  const options = {
    body: (payload.notification && payload.notification.body) || "",
    icon: "/icons/Icon-192.png"
  };
  self.registration.showNotification(title, options);
});
