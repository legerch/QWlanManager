#include "enginemock.h"

/*****************************/
/* Class documentations      */
/*****************************/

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

EngineMock::EngineMock(Manager *parent)
    : ManagerPrivate(parent)
{
    qDebug("Engine mock constructor called");
}

EngineMock::~EngineMock()
{
    qDebug("Engine mock destructor called");
}

void EngineMock::initialize()
{
    qDebug("Engine mock inititialization called");
}

void EngineMock::terminate()
{
    qDebug("Engine mock termination called");
}

ListInterfaces EngineMock::interfaceListRetrieve()
{
    /* Use fixed UIDs: same interfaces must be reported between each retrieval */
    static const QUuid UID_IFACE1("{3f1c2a6e-8d4b-4c1a-9b2e-000000000001}");
    static const QUuid UID_IFACE2("{3f1c2a6e-8d4b-4c1a-9b2e-000000000002}");

    /* Fill with mock values */
    Interface iface1;
    InterfaceData *diface1 = InterfaceData::get(iface1);
    diface1->setUid(UID_IFACE1);
    diface1->setHwAddress("11:22:33:44:55:66");
    diface1->setName("Wifi 1");
    diface1->setDescription("Example of adapter 1");

    Interface iface2;
    InterfaceData *diface2 = InterfaceData::get(iface2);
    diface2->setUid(UID_IFACE2);
    diface2->setHwAddress("77:88:99:00:AA:BB");
    diface2->setName("Wifi 2");
    diface2->setDescription("Example of adapter 2");

    return {iface1, iface2};
}

void EngineMock::interfaceScanNetworksAsync(Interface interface)
{
    handleScanDone(interface, WlanError::WERR_OPERATION_UNSUPPORTED);
}

void EngineMock::interfaceConnectAsync(Interface interface, Network network, QWLANMAN_VAR_UNUSED const QString &password)
{
    handleConnectDone(interface, network.getSsid(), WlanError::WERR_OPERATION_UNSUPPORTED);
}

void EngineMock::interfaceDisconnectAsync(Interface interface)
{
    handleDisconnectDone(interface, WlanError::WERR_OPERATION_UNSUPPORTED);
}

void EngineMock::interfaceForgetAsync(Interface interface, Network network)
{
    handleForgetDone(interface, network, WlanError::WERR_OPERATION_UNSUPPORTED);
}

/*****************************/
/* End namespace             */
/*****************************/

} // namespace qwm

/*****************************/
/* End file                  */
/*****************************/
