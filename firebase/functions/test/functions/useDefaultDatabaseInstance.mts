const firebaseConfiguration = JSON.parse(process.env.FIREBASE_CONFIG ?? "{}");

process.env.FIREBASE_CONFIG = JSON.stringify({
    ...firebaseConfiguration,
    databaseURL: "https://demo-seizon-default-rtdb.firebaseio.com",
});
