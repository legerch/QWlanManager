#ifndef QWLANMAN_MANAGER_PRIV_H
#define QWLANMAN_MANAGER_PRIV_H

#include "datas/interfacedata.h"
#include "datas/networkdata.h"

#include "qwlanmanager/manager.h"

#include <QMutex>

/*****************************/
/* Namespace instructions    */
/*****************************/
namespace qwm
{

/*****************************/
/* Class definitions         */
/*****************************/

class ManagerPrivate
{
    QWLANMAN_DISABLE_COPY(ManagerPrivate)
    Q_DECLARE_PUBLIC(Manager)

public:
    explicit ManagerPrivate(Manager *parent);

    virtual ~ManagerPrivate();

public:
    void callOnManagerThread(std::function<void()> fct);

public:
    void interfaceListUpdate();

    void interfaceScanNetworks(Interface interface);
    void interfaceConnect(Interface interface, Network network, const QString &password);
    void interfaceDisconnect(Interface interface);
    void interfaceForget(Interface interface, Network network);

public:
    virtual void initialize() = 0;
    virtual void terminate() = 0;

protected:
    virtual ListInterfaces interfaceListRetrieve() = 0;

    virtual void interfaceScanNetworksAsync(Interface interface) = 0;
    virtual void interfaceConnectAsync(Interface interface, Network network, const QString &password) = 0;
    virtual void interfaceDisconnectAsync(Interface interface) = 0;
    virtual void interfaceForgetAsync(Interface interface, Network network) = 0;

protected:
    void handleInterfacesListUpdateDone(const ListInterfaces &ifacesAdded, const ListInterfaces &ifacesRemoved);

    void handleScanDone(Interface interface, WlanError idErr, const QString &connectedSsid = QString(), const ListNetworks &listScans = ListNetworks());
    void handleConnectDone(Interface interface, const QString &ssid, WlanError idErr);
    void handleDisconnectDone(Interface interface, WlanError idErr);
    void handleForgetDone(Interface interface, Network network, WlanError idErr);

private:
    void interfaceNetworksMerge(Interface interface, const QString &connectedSsid, const ListNetworks &listScans);

    void requestAdd(Interface interface, const Request &req);
    void requestPerform(Interface interface, const Request &req);
    void requestHandleDone(Interface interface, std::function<void()> cbSignals);

protected:
    mutable QMutex m_mutex;

    MapInterfaces m_currentIfaces;
    Manager *q_ptr;

private:
    WlanOptions m_opts;             /*!< Manager options, can be accessed from multiple threads, so allow access only via getter/setter */
};

/*****************************/
/* End namespaces            */
/*****************************/

} // namespace qwm

#endif // QWLANMAN_MANAGER_PRIV_H
