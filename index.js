const requests = new Map();
let nextId = 1;

(() => {
    'background only'
    const nativeBridge = lynx.getJSModule('GlobalEventEmitter');

    nativeBridge.addListener('xmlhttprequest:load', (event) => {
        const { id, status, responseText } = JSON.parse(event.payload);
        const xhr = requests.get(id);
        if (xhr) {
            xhr.readyState = 4;
            xhr.status = status;
            xhr.responseText = responseText;
            xhr.onload && xhr.onload();
            xhr.onreadystatechange && xhr.onreadystatechange();
        }
    });

    nativeBridge.addListener('xmlhttprequest:error', (event) => {
        const { id, message } = JSON.parse(event.payload);
        const xhr = requests.get(id);
        if (xhr) {
            xhr.readyState = 4;
            xhr.onerror && xhr.onerror(new Error(message));
            xhr.onreadystatechange && xhr.onreadystatechange();
        }
    });

    nativeBridge.addListener('xmlhttprequest:progress', (event) => {
        const { id, loaded, total } = JSON.parse(event.payload);
        const xhr = requests.get(id);
        if (xhr && xhr.onprogress) {
            xhr.onprogress({ loaded, total });
        }
    });

    global.XMLHttpRequest = class XMLHttpRequest {
        constructor() {
            this.id = nextId++;
            this.readyState = 0; // UNSENT
            this.status = 0;
            this.responseText = '';
            this.responseXML = null;
            this.onreadystatechange = null;
            this.onload = null;
            this.onerror = null;
            this.onprogress = null;

            requests.set(this.id, this);
        }

        open(method, url, async = true) {
            if (this.readyState !== 0) {
                return;
            }
            this.method = method;
            this.url = url;
            this.async = async;
            this.readyState = 1; // OPENED
            this.onreadystatechange && this.onreadystatechange();
        }

        send(body = null) {
            if (this.readyState !== 1) {
                return;
            }
            this.readyState = 2; // HEADERS_RECEIVED
            this.onreadystatechange && this.onreadystatechange();
            NativeModules.LynxXMLHttpRequestModule.send(this.id, this.method, this.url, body);
        }

        abort() {
            if (this.readyState === 0 || this.readyState === 4) {
                return;
            }
            this.readyState = 4; // DONE
            this.onreadystatechange && this.onreadystatechange();
            NativeModules.LynxXMLHttpRequestModule.abort(this.id);
        }
    };
})();
