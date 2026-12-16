#ifndef QWLANMAN_DATAS_INTERFACEDATA_H
#define QWLANMAN_DATAS_INTERFACEDATA_H

#include "qwlanmanager/cache/cachepolicy.h"
#include "qwlanmanager/datas/interface.h"
#include "qwlanmanager/datas/network.h"
#include "qwlanmanager/qwlantypes.h"

#include "requests/requestsqueue.h"

#include <QMutex>
#include <QUuid>

#include <any>

/*****************************/
/* Namespace instructions    */
/*****************************/
namespace qwm
{

/*****************************/
/* Class definitions         */
/*****************************/

class InterfaceData
{

public:
    InterfaceData();

public:
    static InterfaceData* get(Interface &interface);
    static const InterfaceData* get(const Interface &interface);

public:
    IfaceState getState() const;
    IfaceOptions getOptions() const;

    QUuid getUid() const;
    QString getHwAddress() const;
    QString getName() const;
    QString getDescription() const;
    CachePolicy getCachePolicy() const;

    MapNetworks getMapNetworks() const;
    ListNetworks getListNetworks() const;
    Network getNetwork(const QString &ssid) const;
    Network getNetworkConnected() const;

    std::any getDataEngine() const;

    RequestsQueue& getRequestsQueueRef();

public:
    void setState(IfaceState idState);
    void setOptions(IfaceOptions opts);

    void setUid(const QUuid &uid);
    void setHwAddress(const QString &hwAddr);
    void setHwAddress(const uchar *buffer, int lenBuffer);
    void setName(const QString &name);
    void setDescription(const QString &desc);
    void setCachePolicy(const CachePolicy &cachePolicy);

    void setConnectedSsid(const QString &ssid = QString());
    void setNetworks(const MapNetworks &mapNets, const QString &connectedSsid);

    void setDataEngine(const std::any &data);

    void updateFrom(const InterfaceData &other);

public:
    bool operator==(const InterfaceData &other) const;
    bool operator!=(const InterfaceData &other) const;

private:
    mutable QMutex m_mutex;

    IfaceState m_state;
    QUuid m_uid;
    QString m_hwAddress;
    QString m_name;
    QString m_description;

    MapNetworks m_mapNets;
    QString m_connectedSsid;

    IfaceOptions m_opts;
    CachePolicy m_cachePolicy;

    RequestsQueue m_reqsQueue;
    std::any m_dataEngine;
};

/*****************************/
/* End namespaces            */
/*****************************/

} // namespace qwm

#endif // QWLANMAN_DATAS_INTERFACEDATA_H
