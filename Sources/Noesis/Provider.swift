import SwiftUI
import Security

struct Reservation {
    let budget:Int
    let used:Int
    let price:Int
    var permitted:Bool { budget>0 && used>=0 && price>0 && used<=budget && price<=budget-used }
}
enum RemoteKey {
    static func url(_ host:String) throws -> URL {
        guard host.range(of:#"^[a-zA-Z0-9][a-zA-Z0-9.-]*\.[a-zA-Z]{2,}$"#,options:.regularExpression) != nil,
              let endpoint = URL(string:"https://"+host.lowercased()+"/v1/chat/completions"),
              endpoint.host == host.lowercased() else { throw StorageIssue("Enter a DNS hostname only.") }
        return endpoint
    }
    static func query(_ host:String) throws -> [String:Any] {
        [kSecClass as String:kSecClassGenericPassword,
         kSecAttrService as String:"local.noesis.study.tutor",
         kSecAttrAccount as String:try url(host).absoluteString]
    }
    static func put(_ host:String,_ token:String) throws {
        let q = try query(host)
        let values:[String:Any] = [kSecValueData as String:Data(token.utf8),kSecAttrAccessible as String:kSecAttrAccessibleWhenUnlockedThisDeviceOnly]
        let result = SecItemUpdate(q as CFDictionary,values as CFDictionary)
        if result == errSecItemNotFound {
            guard SecItemAdd(q.merging(values){_,b in b} as CFDictionary,nil) == errSecSuccess else { throw StorageIssue("Could not store this key.") }
        } else if result != errSecSuccess { throw StorageIssue("Keychain update denied.") }
    }
    static func remove(_ host:String) throws {
        let status = SecItemDelete(try query(host) as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else { throw StorageIssue("Cannot remove this key.") }
    }
    static func read(_ host:String) throws -> String {
        var q = try query(host)
        q[kSecReturnData as String] = true
        var result:CFTypeRef?
        guard SecItemCopyMatching(q as CFDictionary,&result) == errSecSuccess,
              let bytes = result as? Data,let key = String(data:bytes,encoding:.utf8),key.filled else { throw StorageIssue("Save a key for this exact host first.") }
        return key
    }
}
struct CloudSettings:View {
    @Binding var host:String
    @Binding var budget:Int
    @Binding var price:Int
    let used:Int
    @State var secret = ""
    @State var status = ""
    @State var removing = false
    var body:some View {
        VStack(alignment:.leading) {
            Text("Optional HTTPS provider · compatible /v1/chat/completions API. This provider receives the text and any image you approve. Check its privacy terms and set a hard limit with the provider.")
            TextField("Provider hostname only",text:$host).onChange(of:host) { secret = ""; status = "" }
            SecureField("API key",text:$secret)
            HStack {
                Button("Store for this host") {
                    do { try RemoteKey.put(host,secret); secret = ""; status = "Stored in Keychain" }
                    catch { status = error.localizedDescription }
                }.disabled(!secret.filled)
                Button("Remove key") { removing = true }
            }.alert("Delete the stored tutor key for "+host+"?",isPresented:$removing) {
                Button("Cancel",role:.cancel) {}
                Button("Remove",role:.destructive) {
                    do { try RemoteKey.remove(host); status = "Key removed" }
                    catch { status = error.localizedDescription }
                }
            }
            Text(status)
            HStack {
                Text("Lifetime budget, US cents")
                TextField("0",value:$budget,format:.number)
                Text("Reserve per call")
                TextField("0",value:$price,format:.number)
            }
            Text("Reserved so far · \(used)¢. Enter a conservative upper cost including any image. Every attempt reserves the full amount, even on failure. This controls local estimates only. Provider charges can differ.")
        }
    }
}
