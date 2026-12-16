#include "interfacedata.h"

#include <mutex>

/*****************************/
/* Class documentations      */
/*****************************/

/*!
 * \class qwm::InterfaceData
 *
 * \brief Shared datas of an interface
 * \details
 * Datas shared by all copies of a \c qwm::Interface. \n
 * Use \c InterfaceData::get() to access them from inside the library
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

InterfaceData::InterfaceData()
{
    m_state = IfaceState::IFACE_STS_IDLE;
    m_opts = IfaceOption::IFACE_OPT_DEFAULT;
}

/*!
 * \brief Retrieve shared datas of an interface
 *
 * \param[in] interface
 * Interface to use.
 *
 * \warning
 * Returned pointer is only valid while a copy of \a interface is alive:
 * never store it, use it locally.
 *
 * \return
 * Returns pointer to interface shared datas.
 */
InterfaceData* InterfaceData::get(Interface &interface)
{
    return interface.d_ptr.data();
}

/*!
 * \brief Retrieve shared datas of an interface (read-only)
 *
 * \param[in] interface
 * Interface to use.
 *
 * \warning
 * Returned pointer is only valid while a copy of \a interface is alive:
 * never store it, use it locally.
 *
 * \return
 * Returns pointer to interface shared datas.
 */
const InterfaceData* InterfaceData::get(const Interface &interface)
{
    return interface.d_ptr.data();
}

IfaceState InterfaceData::getState() const
{
    QMutexLocker locker(&m_mutex);
    return m_state;
}

IfaceOptions InterfaceData::getOptions() const
{
    QMutexLocker locker(&m_mutex);
    return m_opts;
}

QUuid InterfaceData::getUid() const
{
    QMutexLocker locker(&m_mutex);
    return m_uid;
}

QString InterfaceData::getHwAddress() const
{
    QMutexLocker locker(&m_mutex);
    return m_hwAddress;
}

QString InterfaceData::getName() const
{
    QMutexLocker locker(&m_mutex);
    return m_name;
}

QString InterfaceData::getDescription() const
{
    QMutexLocker locker(&m_mutex);
    return m_description;
}

CachePolicy InterfaceData::getCachePolicy() const
{
    QMutexLocker locker(&m_mutex);
    return m_cachePolicy;
}

MapNetworks InterfaceData::getMapNetworks() const
{
    QMutexLocker locker(&m_mutex);
    return m_mapNets;
}

ListNetworks InterfaceData::getListNetworks() const
{
    QMutexLocker locker(&m_mutex);
    return m_mapNets.values();
}

Network InterfaceData::getNetwork(const QString &ssid) const
{
    QMutexLocker locker(&m_mutex);
    return m_mapNets.value(ssid);
}

Network InterfaceData::getNetworkConnected() const
{
    QMutexLocker locker(&m_mutex);
    return m_mapNets.value(m_connectedSsid);
}

/*!
 * \brief Retrieve engine data related to the interface
 *
 * \return
 * Returns a copy of the stored engine data (handles are copied,
 * not the objects they refer to).
 *
 * \sa setDataEngine()
 */
std::any InterfaceData::getDataEngine() const
{
    QMutexLocker locker(&m_mutex);
    return m_dataEngine;
}

/*!
 * \brief Retrieve requests queue of the interface
 *
 * \warning
 * Returned reference is not protected by the interface lock: requests queue
 * is an internal data, it must only be used from the manager thread.
 *
 * \return
 * Returns reference to the interface requests queue.
 */
RequestsQueue& InterfaceData::getRequestsQueueRef()
{
    return m_reqsQueue;
}

void InterfaceData::setState(IfaceState idState)
{
    QMutexLocker locker(&m_mutex);
    m_state = idState;
}

void InterfaceData::setOptions(IfaceOptions opts)
{
    QMutexLocker locker(&m_mutex);
    m_opts = opts;
}

void InterfaceData::setUid(const QUuid &uid)
{
    QMutexLocker locker(&m_mutex);
    m_uid = uid;
}

void InterfaceData::setHwAddress(const QString &hwAddr)
{
    QMutexLocker locker(&m_mutex);
    m_hwAddress = hwAddr;
}

void InterfaceData::setHwAddress(const uchar *buffer, int lenBuffer)
{
    QString hwAddress;

    /* Format HW address */
    for(int i = 0; i < lenBuffer; ++i){
        if(i){
            hwAddress.append(":");
        }

        const QString strHex = QString("%1").arg(buffer[i], 2, 16, QChar('0'));
        hwAddress.append(strHex.toUpper());
    }

    /* Set HW address */
    setHwAddress(hwAddress);
}

void InterfaceData::setName(const QString &name)
{
    QMutexLocker locker(&m_mutex);
    m_name = name;
}

void InterfaceData::setDescription(const QString &desc)
{
    QMutexLocker locker(&m_mutex);
    m_description = desc;
}

void InterfaceData::setCachePolicy(const CachePolicy &cachePolicy)
{
    QMutexLocker locker(&m_mutex);
    m_cachePolicy = cachePolicy;
}

void InterfaceData::setConnectedSsid(const QString &ssid)
{
    QMutexLocker locker(&m_mutex);
    m_connectedSsid = ssid;
}

/*!
 * \brief Set interface networks and connected network
 *
 * \param[in] mapNets
 * Networks of the interface.
 * \param[in] connectedSsid
 * SSID of the network currently connected, empty if none.
 */
void InterfaceData::setNetworks(const MapNetworks &mapNets, const QString &connectedSsid)
{
    QMutexLocker locker(&m_mutex);

    m_mapNets = mapNets;
    m_connectedSsid = connectedSsid;
}

/*!
 * \brief Set engine data related to the interface
 *
 * \param[in] data
 * Engine data to store. \n
 * Only store handles (shared pointers, pointers, etc...) since this data
 * is copied each time it is retrieved.
 *
 * \sa getDataEngine()
 */
void InterfaceData::setDataEngine(const std::any &data)
{
    QMutexLocker locker(&m_mutex);
    m_dataEngine = data;
}

/*!
 * \brief Update interface properties from other interface datas
 * \details
 * Only properties reported by backends are updated (hardware address,
 * name, description and engine data). \n
 * UID (used as key), state, options, cache policy, networks and requests
 * queue are left untouched.
 *
 * \param[in] other
 * Interface datas to copy (often from an interfaces list retrieval),
 * containing new properties.
 */
void InterfaceData::updateFrom(const InterfaceData &other)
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
    m_hwAddress = other.m_hwAddress;
    m_name = other.m_name;
    m_description = other.m_description;
    m_dataEngine = other.m_dataEngine;
}

bool InterfaceData::operator==(const InterfaceData &other) const
{
    /*
     * Lock both datas at once: std::scoped_lock avoids deadlock
     * whatever the order used by concurrent comparisons
     */
    std::scoped_lock locker(m_mutex, other.m_mutex);

    /* Verify comparaison */
    return m_uid == other.m_uid;
}

bool InterfaceData::operator!=(const InterfaceData &other) const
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
