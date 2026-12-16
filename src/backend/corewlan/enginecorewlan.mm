#include "enginecorewlan.h"

#import <Foundation/Foundation.h>

/*
 * CoreWLAN CWKeychain* functions are declared without C linkage guards,
 * so they would be mangled by Objective-C++ (link errors).
 * Foundation is imported first, so only CoreWLAN headers are under extern "C".
 */
extern "C" {
#   import <CoreWLAN/CoreWLAN.h>
}

#include "qwlanhelper.h"

/*****************************/
/* Namespace documentations  */
/*****************************/

/*!
 * \namespace qwm::CoreWlan
 * \brief Namespace used to manage types
 * from <b>MacOS CoreWLan</b> API.
 * \details
 * For more details, see:
 * - https://developer.apple.com/documentation/corewlan
 * - https://developer.apple.com/documentation/corelocation
 */

/*****************************/
/* Class documentations      */
/*****************************/

/*****************************/
/* Signals documentations    */
/*****************************/

/*****************************/
/* Custom objective-C class  */
/*      WlanDelegate         */
/*       Definitions         */
/*****************************/

@interface WlanDelegate : NSObject<CWEventDelegate>
{
@private
    qwm::EngineCoreWlan *m_engine;
}

- (WlanDelegate*)init:(qwm::EngineCoreWlan *)engine;

@end

/*****************************/
/* C++ Helper definitions    */
/*****************************/

namespace qwm::CoreWlan
{
    using CWInterfacePtr = std::shared_ptr<CWInterface>;
    using CWNetworkPtr = std::shared_ptr<CWNetwork>;
    using WlanDelegatePtr = std::shared_ptr<WlanDelegate>;

    WlanDelegatePtr createApiPtrWlanDelegate(EngineCoreWlan *engine, CWWiFiClient *client);

    CWInterfacePtr makeApiPtrInterface(CWInterface *apiIface);
    CWNetworkPtr makeApiPtrNetwork(CWNetwork *apiNet);

    CWInterface* getApiInterface(const Interface &interface);
    CWNetwork* getApiNetwork(const Network &network);

    WlanError convertErrFromApi(const NSError *apiErr);
    void logErrFromApi(const NSError *apiErr);

    AuthAlgo convertAuthFromApi(CWSecurity apiAuth);
    AuthAlgo searchAuthFromNet(const CWNetwork *apiNet);

} // qwm::CoreWlan

/*****************************/
/* Custom objective-C class  */
/*      WlanDelegate         */
/*     Implementations       */
/*****************************/

@implementation WlanDelegate

- (WlanDelegate*)init:(qwm::EngineCoreWlan *)engine
{
    self = [super init];

    m_engine = engine;

    return self;
}

- (void)ssidDidChangeForWiFiInterfaceWithName:(NSString *)interfaceName
{
    /*
     * Called from a CoreWlan queue: perform CoreWlan calls here (they
     * can be blocking), then post the event to the manager thread
     */
    qwm::EngineCoreWlan *engine = m_engine;

    CWInterface *apiIface = [[CWWiFiClient sharedWiFiClient] interfaceWithName:interfaceName];
    const QString ifaceName = QString::fromNSString(interfaceName);
    const QString newSsid = QString::fromNSString([apiIface ssid]);

    engine->eventPost([engine, ifaceName, newSsid]{
        engine->handleEventSsidChanged(ifaceName, newSsid);
    });
}

@end

/*****************************/
/* Start namespace           */
/*****************************/

namespace qwm
{

/*****************************/
/* Define constants          */
/*****************************/
const QUuid EngineCoreWlan::NS_UID = QUuid("{019812a3-ce07-7259-8f98-046be5b56d6e}");

/*****************************/
/* Helper implementations    */
/*****************************/

CoreWlan::WlanDelegatePtr CoreWlan::createApiPtrWlanDelegate(EngineCoreWlan *engine, CWWiFiClient *client)
{
    /* Create instance */
    WlanDelegate *apiDelegate = [[WlanDelegate alloc] init:engine];

    /* Set events to manage */
    const QList<CWEventType> events = {
        CWEventTypeSSIDDidChange
    };

    NSError *apiErr = nil;
    for(auto it = events.cbegin(); it != events.cend(); ++it){
        [client startMonitoringEventWithType:*it error:&apiErr];
        if(apiErr){
            const WlanError idErr = CoreWlan::convertErrFromApi(apiErr);
            qWarning("Unable to monitor event [id-event: %d, id-err: %d]", static_cast<int>(*it), QWLANMAN_E2I(idErr));
        }
    }

    /* Associate delegate to client */
    client.delegate = apiDelegate;

    /* Create shared pointer */
    return std::shared_ptr<WlanDelegate>(apiDelegate, [client](WlanDelegate *ptr){
        // Stop receiving events before releasing delegate (only if client still uses this delegate)
        if(client.delegate == ptr){
            [client stopMonitoringAllEventsAndReturnError:nil];
            client.delegate = nil;
        }

        // Release the delegate
        [ptr release];
    });
}

CoreWlan::CWInterfacePtr CoreWlan::makeApiPtrInterface(CWInterface *apiIface)
{
    return CWInterfacePtr([apiIface retain], [](CWInterface *ptr){
        [ptr release];
    });
}

CoreWlan::CWNetworkPtr CoreWlan::makeApiPtrNetwork(CWNetwork *apiNet)
{
    return CWNetworkPtr([apiNet retain], [](CWNetwork *ptr){
        [ptr release];
    });
}

CWInterface* CoreWlan::getApiInterface(const Interface &interface)
{
    CWInterfacePtr iface = std::any_cast<CWInterfacePtr>(InterfaceData::get(interface)->getDataEngine());
    return iface.get();
}

CWNetwork* CoreWlan::getApiNetwork(const Network &network)
{
    CWNetworkPtr net = std::any_cast<CWNetworkPtr>(NetworkData::get(network)->getDataEngine());
    return net.get();
}

WlanError CoreWlan::convertErrFromApi(const NSError *apiErr)
{
    /* Do error is set ? */
    if(!apiErr){
        return WlanError::WERR_NO_ERROR;
    }

    /* Convert code error to their equivalent */
    WlanError idErr = WlanError::WERR_API_INTERNAL;
    switch(apiErr.code)
    {
        case kCWNoErr:                      idErr = WlanError::WERR_NO_ERROR; break;

        case kCWInvalidFormatErr:           idErr = WlanError::WERR_ITEM_INVALID; break;

        case kCWNotSupportedErr:
        case kCWUnsupportedCapabilitiesErr: idErr = WlanError::WERR_OPERATION_UNSUPPORTED; break;

        case kCWTimeoutErr:                 idErr = WlanError::WERR_OPERATION_TIMEOUT; break;

        case kCWInvalidParameterErr:
        case kCWSupplicantTimeoutErr:       idErr = WlanError::WERR_NET_PASSKEY; break;

        default:                            logErrFromApi(apiErr); break;
    }

    return idErr;
}

void CoreWlan::logErrFromApi(const NSError *apiErr)
{
    const QString domain = QString::fromNSString(apiErr.domain);
    const QString desc = QString::fromNSString(apiErr.localizedDescription);
    const int idErr = static_cast<int>(apiErr.code);

    qWarning("Unable to convert NSError [domain: '%s', code: %d, description: '%s']", qUtf8Printable(domain), idErr, qUtf8Printable(desc));
}

AuthAlgo CoreWlan::convertAuthFromApi(CWSecurity apiAuth)
{
    AuthAlgo idAuth = AuthAlgo::AUTH_ALGO_UNKNOWN;

    switch(apiAuth)
    {
        case kCWSecurityNone:           idAuth = AuthAlgo::AUTH_ALGO_OPEN; break;

        case kCWSecurityWPA2Personal:
        case kCWSecurityPersonal:       idAuth = AuthAlgo::AUTH_ALGO_WPA2_PERSONAL; break;

        case kCWSecurityWPA2Enterprise:
        case kCWSecurityEnterprise:     idAuth = AuthAlgo::AUTH_ALGO_WPA2_ENTERPRISE; break;

        case kCWSecurityWPA3Personal:
        case kCWSecurityWPA3Transition: idAuth = AuthAlgo::AUTH_ALGO_WPA3_PERSONAL; break;

        case kCWSecurityWPA3Enterprise: idAuth = AuthAlgo::AUTH_ALGO_WPA3_ENTERPRISE; break;

        default:                        qWarning("Unable to convert authentication algorithm from API [id: %d]", static_cast<int>(apiAuth)); break;
    }

    return idAuth;
}

AuthAlgo CoreWlan::searchAuthFromNet(const CWNetwork *apiNet)
{
    /* Define list of tracked auth algorithms (order is important since a network can support multiple auth algos !) */
    static const QList<CWSecurity> TRACKED_AUTHS = {
        kCWSecurityNone,
        kCWSecurityWPA2Enterprise, kCWSecurityWPA2Personal,
        kCWSecurityWPA3Enterprise, kCWSecurityWPA3Personal, kCWSecurityWPA3Transition,
        kCWSecurityEnterprise, kCWSecurityPersonal
    };

    /* Find current security type */
    for(auto it = TRACKED_AUTHS.cbegin(); it != TRACKED_AUTHS.cend(); ++it){
        if([apiNet supportsSecurity:*it]){
            return convertAuthFromApi(*it);
        }
    }

    return AuthAlgo::AUTH_ALGO_UNKNOWN;
}

/*****************************/
/* Class definitions         */
/* HandleCoreWlan            */
/*****************************/

class HandleCoreWlan
{
public:
    static CWWiFiClient* instance();
};

/*****************************/
/* Functions implementation  */
/*      HandleCoreWlan       */
/*****************************/

CWWiFiClient* HandleCoreWlan::instance()
{
    static CWWiFiClient* client = [[CWWiFiClient sharedWiFiClient] retain];
    return client;
}

/*****************************/
/* Functions implementation  */
/*      WorkerCoreWlan       */
/*****************************/

WorkerCoreWlan::WorkerCoreWlan(QObject *parent)
    : QObject{parent}
{
    /* Nothing to do */
}

WorkerCoreWlan::~WorkerCoreWlan()
{
    /* Nothing to do */
}

void WorkerCoreWlan::performScan(const qwm::Interface &interface)
{
    /* Retrieve list of available networks */
    CWInterface *apiIface = CoreWlan::getApiInterface(interface);

    NSError *apiErr = nil;
    NSSet<CWNetwork*> *apiListNets = [apiIface scanForNetworksWithName:nil includeHidden:FALSE error:&apiErr];

    const WlanError scanResult = CoreWlan::convertErrFromApi(apiErr);
    if(scanResult != WlanError::WERR_NO_ERROR){
        Q_EMIT sScanDone(interface, scanResult, QString(), ListNetworks());
        return;
    }

    /* Prepare list of networks */
    ListNetworks listScans;
    QSet<QString> ssidsFound;

    /* Retrieve list of known profiles (and put in cache) */
    const NSOrderedSet<CWNetworkProfile *> *apiListProfiles = [[apiIface configuration] networkProfiles];

    QSet<QString> cacheProfiles;
    for(const CWNetworkProfile *profile : apiListProfiles){
        const QString ssid = QString::fromNSString(profile.ssid);
        cacheProfiles.insert(ssid);
    }

    /* Register networks */
    for(CWNetwork *apiNet : apiListNets){
        // Verify that network is infrastructure-based (is an access-point)
        if([apiNet ibss]){
            continue;
        }

        /*
         * Verify that network is not already registered
         * CoreWlan returns duplicated networks when SSID uses multiple
         * BSSIDs, so we have to filter them.
         * Also filter hidden networks
         */
        const QString ssid = QString::fromNSString(apiNet.ssid);
        if(ssid.isEmpty() || ssidsFound.contains(ssid)){
            continue;
        }
        ssidsFound.insert(ssid);

        // Set profile infos
        QString profile;
        if(cacheProfiles.contains(ssid)){
            profile = ssid;
        }

        // Set network properties
        Network net;
        NetworkData *dnet = NetworkData::get(net);

        dnet->setSsid(ssid);
        dnet->setProfileName(profile);
        dnet->setAuthAlgo(CoreWlan::searchAuthFromNet(apiNet));
        dnet->setCipherAlgo(CipherAlgo::CIPHER_ALGO_UNKNOWN);
        dnet->setSignalQuality(Helper::calcSignalPercent(apiNet.rssiValue, apiNet.noiseMeasurement));
        dnet->setDataEngine(CoreWlan::makeApiPtrNetwork(apiNet));

        listScans.append(net);
    }

    /* Retrieve current connected network */
    const QString connectedSsid = QString::fromNSString(apiIface.ssid);

    /* Worker has finished the scan request */
    Q_EMIT sScanDone(interface, scanResult, connectedSsid, listScans);
}

void WorkerCoreWlan::performConnect(const Interface &interface, const Network &network, const QString &passwd, qwm::WlanOptions opts)
{
    /* Prepare connection request arguments */
    CWInterface *apiIface = CoreWlan::getApiInterface(interface);
    CWNetwork *apiNet = CoreWlan::getApiNetwork(network);

    /* Prepare password (manager ensures that secured networks have a password or a known profile) */
    NSString *apiPwd = nil;

    // Open network: no password required (keep "nil")
    if(!authAlgoRequiresPassword(network.getAuthAlgo())){
        /* Nothing to do */

    // Use stored credentials
    }else if(passwd.isEmpty()){
        // Do we allow to ask for admin access ?
        if(!opts.testFlag(WlanOption::WOPT_ALLOW_ADMIN_REQUESTS)){
            Q_EMIT sConnectDone(interface, network, WlanError::WERR_NET_PASSKEY);
            return;
        }

        // Retrieve password from system credential (require temporary admin access)
        OSStatus idResult = CWKeychainFindWiFiPassword(kCWKeychainDomainSystem, [apiNet ssidData], &apiPwd);
        if(idResult != errSecSuccess){
            qWarning("Unable to retrieve wifi credentials from keychain [ssid: '%s', id-err: %d]", qUtf8Printable(network.getSsid()), idResult);
            Q_EMIT sConnectDone(interface, network, WlanError::WERR_NET_PASSKEY);
            return;
        }

    /* Use an explicit password */
    }else{
        apiPwd = passwd.toNSString();
    }

    /* Perform connection request */
    NSError *apiErr = nil;
    bool succeed = [apiIface associateToNetwork:apiNet password:apiPwd error:&apiErr];
    if(!succeed){
        const WlanError idErr = CoreWlan::convertErrFromApi(apiErr);

        qCritical("Failed to perform connection request [err: %d]", QWLANMAN_E2I(idErr));
        Q_EMIT sConnectDone(interface, network, idErr);
        return;
    }

    Q_EMIT sConnectDone(interface, network, WlanError::WERR_NO_ERROR);
}

void WorkerCoreWlan::performDisconnect(const Interface &interface)
{
    CWInterface *apiIface = CoreWlan::getApiInterface(interface);
    [apiIface disassociate];

    Q_EMIT sDisconnectDone(interface, WlanError::WERR_NO_ERROR);
}

/*!
 * \brief WorkerCoreWlan::performForget
 * \param interface
 * \param network
 * \param opts
 *
 * \warning
 * We can't use this method since that would require too high level privileges.
 * So keep it just as a reminder
 */
void WorkerCoreWlan::performForget(const Interface &interface, const Network &network, WlanOptions opts)
{
    /* Do we allow to ask for admin access ? */
    if(!opts.testFlag(WlanOption::WOPT_ALLOW_ADMIN_REQUESTS)){
        Q_EMIT sForgetDone(interface, network, WlanError::WERR_OPERATION_DENIED);
        return;
    }

    /* Delete password for network (require temporary admin access) */
    CWNetwork *apiNet = CoreWlan::getApiNetwork(network);
    OSStatus idResult = CWKeychainDeleteWiFiPassword(kCWKeychainDomainSystem, [apiNet ssidData]);
    if(idResult != errSecSuccess){
        qWarning("Unable to delete wifi credentials from keychain [ssid: '%s', id-err: %d]", qUtf8Printable(network.getSsid()), idResult);
        Q_EMIT sForgetDone(interface, network, WlanError::WERR_OPERATION_DENIED);
        return;
    }

    Q_EMIT sForgetDone(interface, network, WlanError::WERR_NO_ERROR);
}

/*****************************/
/* Functions implementation  */
/*      EngineCoreWlan       */
/*****************************/

EngineCoreWlan::EngineCoreWlan(Manager *parent)
    : ManagerPrivate(parent)
{
    /* Nothing to do */
}

EngineCoreWlan::~EngineCoreWlan()
{
    /* Nothing to do */
}

void EngineCoreWlan::initialize()
{
    /* Create events delegate */
    m_delegate = CoreWlan::createApiPtrWlanDelegate(this, HandleCoreWlan::instance());

    /* Create worker thread */
    m_worker = new WorkerCoreWlan();
    m_worker->moveToThread(&m_thread);

    QObject::connect(&m_thread, &QThread::finished, m_worker, &QObject::deleteLater);

    /* Connect worker signals */
    registerWorkerEvents();

    /* Start worker thread */
    m_thread.start();
}

void EngineCoreWlan::terminate()
{
    /* Stop receiving CoreWlan events (see delegate deleter) */
    m_delegate.reset();

    /* Stop worker thread */
    m_thread.quit();
    m_thread.wait();
}

ListInterfaces EngineCoreWlan::interfaceListRetrieve()
{
    ListInterfaces listIfaces;

    /* Retrieve available interfaces */
    CWWiFiClient *client = HandleCoreWlan::instance();
    NSArray<CWInterface *> *listInterfaces = [client interfaces];

    /* Parse each interface */
    for(CWInterface *apiIface : listInterfaces){
        // Generate UID
        const QString name = QString::fromNSString([apiIface interfaceName]);
        const QString hwAddr = QString::fromNSString([apiIface hardwareAddress]);

        const QUuid uid = QUuid::createUuidV5(NS_UID, name);

        // Register interface
        Interface iface;
        InterfaceData *diface = InterfaceData::get(iface);

        diface->setUid(uid);
        diface->setHwAddress(hwAddr);
        diface->setName(name);
        diface->setDescription("");

        diface->setDataEngine(CoreWlan::makeApiPtrInterface(apiIface));

        listIfaces.append(iface);
    }

    return listIfaces;
}

void EngineCoreWlan::interfaceScanNetworksAsync(Interface interface)
{
#if QT_VERSION >= QT_VERSION_CHECK(6, 0, 0)
    QMetaObject::invokeMethod(m_worker, &WorkerCoreWlan::performScan, Qt::QueuedConnection, interface);
#else
    QMetaObject::invokeMethod(m_worker, "performScan", Qt::QueuedConnection,
        Q_ARG(qwm::Interface, interface)
    );
#endif
}

void EngineCoreWlan::interfaceConnectAsync(Interface interface, Network network, const QString &password)
{
#if QT_VERSION >= QT_VERSION_CHECK(6, 0, 0)
    QMetaObject::invokeMethod(m_worker, &WorkerCoreWlan::performConnect, Qt::QueuedConnection, interface, network, password, q_ptr->getOptions());
#else
    QMetaObject::invokeMethod(m_worker, "performConnect", Qt::QueuedConnection,
        Q_ARG(qwm::Interface, interface),
        Q_ARG(qwm::Network, network),
        Q_ARG(QString, password),
        Q_ARG(qwm::WlanOptions, q_ptr->getOptions())
    );
#endif
}

void EngineCoreWlan::interfaceDisconnectAsync(Interface interface)
{
#if QT_VERSION >= QT_VERSION_CHECK(6, 0, 0)
    QMetaObject::invokeMethod(m_worker, &WorkerCoreWlan::performDisconnect, Qt::QueuedConnection, interface);
#else
    QMetaObject::invokeMethod(m_worker, "performDisconnect", Qt::QueuedConnection,
        Q_ARG(qwm::Interface, interface)
    );
#endif
}

void EngineCoreWlan::interfaceForgetAsync(Interface interface, Network network)
{
    /**
     * CoreWlan doesn't allow to programmatically forget a network (or required too high level
     * of permissions), so consider the method as unsupported.
     */
    handleForgetDone(interface, network, WlanError::WERR_OPERATION_UNSUPPORTED);
}

void EngineCoreWlan::registerWorkerEvents()
{
    QObject::connect(m_worker, &WorkerCoreWlan::sScanDone, q_ptr, [this](const Interface &interface, WlanError result, const QString &connectedSsid, const ListNetworks &listScans){
        handleScanDone(interface, result, connectedSsid, listScans);
    });

    QObject::connect(m_worker, &WorkerCoreWlan::sConnectDone, q_ptr, [this](const qwm::Interface &interface, const qwm::Network &network, qwm::WlanError result){
        handleConnectDone(interface, network.getSsid(), result);
    });

    QObject::connect(m_worker, &WorkerCoreWlan::sDisconnectDone, q_ptr, [this](const Interface &interface, WlanError result){
        handleDisconnectDone(interface, result);
    });
}

/*!
 * \brief Post a function to be executed on the manager thread
 * \details
 * CoreWlan events are received from a CoreWlan queue, not from the
 * thread owning the manager. To avoid any data race, events callbacks
 * must not touch engine state directly: they copy needed datas and
 * post the work with this method.
 *
 * \param[in] fct
 * Function to execute on the manager thread. \n
 * If the manager is destroyed before the event is processed,
 * the function is discarded.
 */
void EngineCoreWlan::eventPost(std::function<void()> fct)
{
    QMetaObject::invokeMethod(q_ptr, std::move(fct), Qt::QueuedConnection);
}

void EngineCoreWlan::handleEventSsidChanged(const QString &ifaceName, const QString &newSsid)
{
    /* Retrieve associated interface */
    Interface iface = m_currentIfaces.value(createUidInterface(ifaceName));
    if(!iface.isValid()){
        qWarning("Received event 'SSID changed' on unknown interface '%s'", qUtf8Printable(ifaceName));
        return;
    }

    /**
     *  Do we need to manage this event ?
     *  Use those events only to track "external changes" (from
     *  UI or other apps) since request performed by the lib itself
     *  are already handled
     */
    if(iface.isBusy()){
        return;
    }

    /* Manage event */
    Network prevNet = iface.getNetworkConnected();
    const QString prevSsid = (prevNet.isValid() ? prevNet.getSsid() : "");

    // Do SSID has really changed ?
    // (perform debouncing since this event can be fired 3/4 times for one connection)
    if(prevSsid == newSsid){
        return;
    }

    // Did we disconnect ?
    if(newSsid.isEmpty()){
        handleDisconnectDone(iface, WlanError::WERR_NO_ERROR);
        return;
    }

    // Connection has been performed, did the network has been scanned ?
    Network net = iface.getNetwork(newSsid);
    if(net.isValid()){
        handleConnectDone(iface, newSsid, WlanError::WERR_NO_ERROR);

    // Network has not been scanned, so we must force the scan to retrieve network properties
    }else{
        interfaceScanNetworks(iface);
    }
}

QUuid EngineCoreWlan::createUidInterface(const QString &ifaceName)
{
    return QUuid::createUuidV5(NS_UID, ifaceName);
}

/*****************************/
/* End namespace             */
/*****************************/

} // namespace qwm

/*****************************/
/* End file                  */
/*****************************/
