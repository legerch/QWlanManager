#include "networkdata.h"

#include <mutex>

/*****************************/
/* Class documentations      */
/*****************************/

/*!
 * \class qwm::NetworkData
 *
 * \brief Shared datas of a network
 * \details
 * Datas shared by all copies of a \c qwm::Network. \n
 * Use \c NetworkData::get() to access them from inside the library
 * (backends and manager).
 *
 * \note
 * This class is thread-safe.
 */

/*****************************/
/* Signals documentations    */
/*****************************/


/*****************************/
/* Start namespace           */
/*****************************/

namespace qwm
{

/*****************************/
/* Functions implementation  */
/*****************************/

NetworkData::NetworkData()
{
    m_idAuth = AuthAlgo::AUTH_ALGO_UNKNOWN;
    m_idCipher = CipherAlgo::CIPHER_ALGO_UNKNOWN;
    m_signalQuality = 0;
}

/*!
 * \brief Retrieve shared datas of a network
 *
 * \param[in] network
 * Network to use.
 *
 * \warning
 * Returned pointer is only valid while a copy of \a network is alive:
 * never store it, use it locally.
 *
 * \return
 * Returns pointer to network shared datas.
 */
NetworkData* NetworkData::get(Network &network)
{
    return network.d_ptr.data();
}

/*!
 * \brief Retrieve shared datas of a network (read-only)
 *
 * \param[in] network
 * Network to use.
 *
 * \warning
 * Returned pointer is only valid while a copy of \a network is alive:
 * never store it, use it locally.
 *
 * \return
 * Returns pointer to network shared datas.
 */
const NetworkData* NetworkData::get(const Network &network)
{
    return network.d_ptr.data();
}

QString NetworkData::getSsid() const
{
    QMutexLocker locker(&m_mutex);
    return m_ssid;
}

QString NetworkData::getProfileName() const
{
    QMutexLocker locker(&m_mutex);
    return m_profileName;
}

AuthAlgo NetworkData::getAuthAlgo() const
{
    QMutexLocker locker(&m_mutex);
    return m_idAuth;
}

CipherAlgo NetworkData::getCipherAlgo() const
{
    QMutexLocker locker(&m_mutex);
    return m_idCipher;
}

uint NetworkData::getSignalQuality() const
{
    QMutexLocker locker(&m_mutex);
    return m_signalQuality;
}

/*!
 * \brief Retrieve engine data related to the network
 *
 * \return
 * Returns a copy of the stored engine data (handles are copied,
 * not the objects they refer to).
 *
 * \sa setDataEngine()
 */
std::any NetworkData::getDataEngine() const
{
    QMutexLocker locker(&m_mutex);
    return m_dataEngine;
}

/*!
 * \brief Retrieve cache informations of the network
 *
 * \warning
 * Returned reference is not protected by the network lock. \n
 * Cache informations are internal datas, they must only be used from the manager thread.
 *
 * \return
 * Returns reference to the network cache informations.
 */
CacheInfo& NetworkData::getCacheRef()
{
    return m_cache;
}

void NetworkData::setSsid(const QString &ssid)
{
    QMutexLocker locker(&m_mutex);
    m_ssid = ssid;
}

void NetworkData::setProfileName(const QString &profile)
{
    QMutexLocker locker(&m_mutex);
    m_profileName = profile;
}

void NetworkData::setAuthAlgo(AuthAlgo idAuth)
{
    QMutexLocker locker(&m_mutex);
    m_idAuth = idAuth;
}

void NetworkData::setCipherAlgo(CipherAlgo idCipher)
{
    QMutexLocker locker(&m_mutex);
    m_idCipher = idCipher;
}

void NetworkData::setSignalQuality(uint quality)
{
    QMutexLocker locker(&m_mutex);
    m_signalQuality = quality;
}

/*!
 * \brief Set engine data related to the network
 *
 * \param[in] data
 * Engine data to store. \n
 * Only store handles (shared pointers, pointers, etc...) since this data
 * is copied each time it is retrieved.
 *
 * \sa getDataEngine()
 */
void NetworkData::setDataEngine(const std::any &data)
{
    QMutexLocker locker(&m_mutex);
    m_dataEngine = data;
}

/*!
 * \brief Update network properties from other network datas
 *
 * \param[in] other
 * Network datas to copy (often from a scan), containing new properties.
 */
void NetworkData::updateFrom(const NetworkData &other)
{
    /* Same datas, nothing to do (locking same mutex twice would deadlock) */
    if(&other == this){
        return;
    }

    /*
     * Lock both datas at once: std::scoped_lock avoids deadlock
     * whatever the order used by concurrent updates
     */
    std::scoped_lock locker(m_mutex, other.m_mutex);

    /* Update properties */
    m_profileName = other.m_profileName;
    m_idAuth = other.m_idAuth;
    m_idCipher = other.m_idCipher;
    m_signalQuality = other.m_signalQuality;
    m_dataEngine = other.m_dataEngine;
}

bool NetworkData::operator==(const NetworkData &other) const
{
    /*
     * Lock both datas at once: std::scoped_lock avoids deadlock
     * whatever the order used by concurrent comparisons
     */
    std::scoped_lock locker(m_mutex, other.m_mutex);

    /* Verify comparaison */
    return m_ssid == other.m_ssid
        && m_profileName == other.m_profileName
        && m_idAuth == other.m_idAuth
        && m_idCipher == other.m_idCipher;
}

bool NetworkData::operator!=(const NetworkData &other) const
{
    return !(*this == other);
}

/*****************************/
/* End namespace             */
/*****************************/

} // namespace qwm

/*****************************/
/* End file                  */
/*****************************/
