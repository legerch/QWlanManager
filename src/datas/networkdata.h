#ifndef QWLANMAN_DATAS_NETWORKDATA_H
#define QWLANMAN_DATAS_NETWORKDATA_H

#include <QMutex>
#include <QString>

#include <any>

#include "cache/cacheinfo.h"

#include "qwlanmanager/datas/network.h"
#include "qwlanmanager/qwlantypes.h"

/*****************************/
/* Namespace instructions    */
/*****************************/
namespace qwm
{

/*****************************/
/* Class definitions         */
/*****************************/

class NetworkData
{

public:
    NetworkData();

public:
    static NetworkData* get(Network &network);
    static const NetworkData* get(const Network &network);

public:
    QString getSsid() const;
    QString getProfileName() const;
    AuthAlgo getAuthAlgo() const;
    CipherAlgo getCipherAlgo() const;
    uint getSignalQuality() const;
    std::any getDataEngine() const;
    
    CacheInfo& getCacheRef();

public:
    void setSsid(const QString &ssid);
    void setProfileName(const QString &profile);
    void setAuthAlgo(AuthAlgo idAuth);
    void setCipherAlgo(CipherAlgo idCipher);
    void setSignalQuality(uint quality);
    void setDataEngine(const std::any &data);

    void updateFrom(const NetworkData &other);

public:
    bool operator==(const NetworkData &other) const;
    bool operator!=(const NetworkData &other) const;

private:
    mutable QMutex m_mutex;

    QString m_ssid;
    QString m_profileName;
    AuthAlgo m_idAuth;
    CipherAlgo m_idCipher;
    uint m_signalQuality;

    CacheInfo m_cache;

    std::any m_dataEngine;
};

/*****************************/
/* End namespaces            */
/*****************************/

} // namespace qwm

#endif // QWLANMAN_DATAS_NETWORKDATA_H
