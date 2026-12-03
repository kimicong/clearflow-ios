let cachedState: { response: unknown; timestamp: number } | undefined;

function sendNative(message: Record<string, unknown>, callback: (response: unknown) => void) {
  try {
    browser.runtime.sendNativeMessage('com.keepxclean.ios', message, (response) => {
      void browser.runtime.lastError;
      callback(response);
    });
  } catch {
    callback(undefined);
  }
}

browser.runtime.onMessage.addListener((message, _sender, sendResponse) => {
  if (!message || typeof message.type !== 'string') return false;
  if (message.type === 'getState' && cachedState && Date.now() - cachedState.timestamp < 500) {
    sendResponse(cachedState.response);
    return false;
  }
  sendNative(message, (response) => {
    if (message.type === 'getState' && response) {
      cachedState = { response, timestamp: Date.now() };
    }
    if (message.type === 'recordLogs' || message.type === 'addWhitelist') cachedState = undefined;
    sendResponse(response);
  });
  return true;
});
