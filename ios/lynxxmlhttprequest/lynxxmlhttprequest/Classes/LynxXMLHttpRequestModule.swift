import Foundation

@objcMembers
public final class LynxXMLHttpRequestModule: NSObject, LynxModule {
    
    // MARK: - LynxModule Protocol
    
    @objc public static var name: String {
        return "LynxXMLHttpRequestModule"
    }
    
    @objc public static var methodLookup: [String: String] {
        return [
            "send": NSStringFromSelector(#selector(send(_:method:url:body:))),
            "abort": NSStringFromSelector(#selector(abort(_:)))
        ]
    }
    
    // MARK: - Private Properties
    
    private var tasks: [Int: URLSessionDataTask] = [:]
    private let session = URLSession.shared
    
    // MARK: - Initialization
    
    @objc public init(param: Any) {
        super.init()
    }
    
    @objc public override init() {
        super.init()
    }
    
    // MARK: - Public Methods
    
    @objc func send(_ id: Int, method: String, url: String, body: String?) {
        print("LynxXMLHttpRequestModule: Sending request id: \(id), method: \(method), url: \(url) with body: \(body ?? "nil")")
        
        guard let requestURL = URL(string: url) else {
            emitError(id: id, message: "Invalid URL: \(url)")
            return
        }
        
        var request = URLRequest(url: requestURL)
        request.httpMethod = method.uppercased()
        
        if let body = body {
            request.httpBody = body.data(using: .utf8)
            request.setValue("application/json; charset=utf-8", forHTTPHeaderField: "Content-Type")
        }
        
        let task = session.dataTask(with: request) { [weak self] data, response, error in
            guard let self = self else { return }
            
            defer {
                self.tasks.removeValue(forKey: id)
            }
            
            if let error = error {
                self.emitError(id: id, message: error.localizedDescription)
                return
            }
            
            guard let httpResponse = response as? HTTPURLResponse else {
                self.emitError(id: id, message: "Invalid response from server")
                return
            }
            
            let responseText = String(data: data ?? Data(), encoding: .utf8) ?? ""
            self.emitLoad(id: id, status: httpResponse.statusCode, responseText: responseText)
        }
        
        tasks[id] = task
        task.resume()
    }
    
    @objc func abort(_ id: Int) {
        print("LynxXMLHttpRequestModule: Aborting request id: \(id)")
        tasks[id]?.cancel()
        tasks.removeValue(forKey: id)
    }
    
    // MARK: - Event Emission Methods
    
    private func emitLoad(id: Int, status: Int, responseText: String) {
        let payload = ["id": id, "status": status, "responseText": responseText] as [String: Any]
        let json = createJSONString(payload)
        emitEvent(eventName: "xmlhttprequest:load", jsonData: json)
    }
    
    private func emitError(id: Int, message: String) {
        let payload = ["id": id, "message": message] as [String: Any]
        let json = createJSONString(payload)
        emitEvent(eventName: "xmlhttprequest:error", jsonData: json)
    }
    
    private func createJSONString(_ dictionary: [String: Any]) -> String {
        do {
            let jsonData = try JSONSerialization.data(withJSONObject: dictionary, options: [])
            return String(data: jsonData, encoding: .utf8) ?? "{}"
        } catch {
            print("LynxXMLHttpRequestModule: Error creating JSON: \(error.localizedDescription)")
            return "{}"
        }
    }
    
    private func emitEvent(eventName: String, jsonData: String) {
        print("LynxXMLHttpRequestModule: Emitting event: \(eventName) with payload: \(jsonData)")
        
        DispatchQueue.main.async {
            // This would need to be implemented based on how Lynx handles event emission on iOS
            // The exact implementation depends on the iOS Lynx runtime's event system
            // You may need to access the Lynx context or runtime to emit global events
            
            // Placeholder for event emission - replace with actual Lynx iOS event emission
            NotificationCenter.default.post(
                name: NSNotification.Name(eventName),
                object: nil,
                userInfo: ["payload": jsonData]
            )
        }
    }
}
