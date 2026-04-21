'use strict';

const { SpotwareClientSocket, ProtoOAPayloadType, FACTORY } = require('@claasahl/spotware-adapter');

class SpotwareHandler {
    constructor(config) {
        this.config = config;
        this.symbolData = null;
        this.socketClient = config.client; // إضافة مرجع لعميل Socket.IO
    }

    handleVersion(client, payload) {
        console.log(`Server version: ${payload.version}`);
        client.write(FACTORY.PROTO_OA_APPLICATION_AUTH_REQ({
            clientId: this.config.clientId,
            clientSecret: this.config.clientSecret
        }));
    }

    handleAuth(client) {
        console.log('Authentication successful, checking environment...');
        console.log('Current host:', this.config.host);

        // التأكد من الاتصال بالبيئة الصحيحة قبل مصادقة الحساب
        if (!this.config.host || !this.config.host.includes('ctraderapi.com')) {
            this.socketClient.emit('error', {
                errorCode: 'INVALID_HOST',
                description: 'Invalid API environment',
                isAuth: false
            });
            return;
        }

        client.write(FACTORY.PROTO_OA_ACCOUNT_AUTH_REQ({
            ctidTraderAccountId: this.config.tradingAccount.id,
            accessToken: this.config.tradingAccount.accessToken
        }));
    }

    handleAccountAuth(client, payload) {
        console.log('Account authorization successful');
        // console.log(payload);

        if (this.socketClient) {
            this.socketClient.emit('auth', {
                isAuth: true,
                description: 'you ara Ready'
            });
        }
        //enable this line to get symbols list

        // client.write(FACTORY.PROTO_OA_SYMBOLS_LIST_REQ({
        //     ctidTraderAccountId: this.config.tradingAccount.id
        // }));
    }

    handleSymbolsList(client, payload) {
        const symbolToTrade = payload.symbol.find(s => s.symbolName === this.config.trading.symbol);
        if (symbolToTrade) {
            this.symbolData = symbolToTrade;
            this.subscribeToSymbol(client, symbolToTrade);

            // إرسال معلومات الرمز للعميل
            if (this.socketClient) {
                this.socketClient.emit('symbolInfo', {
                    symbolId: symbolToTrade.symbolId,
                    symbolName: symbolToTrade.symbolName
                });
            }
        } else {
            console.error(`Symbol ${this.config.trading.symbol} not found`);
            if (this.socketClient) {
                this.socketClient.emit('error', {
                    message: `Symbol ${this.config.trading.symbol} not found`
                });
            }
        }
    }

    subscribeToSymbol(client, symbol) {
        client.write(FACTORY.PROTO_OA_SUBSCRIBE_SPOTS_REQ({
            ctidTraderAccountId: this.config.tradingAccount.id,
            symbolId: [symbol.symbolId]
        }));

        client.write(FACTORY.PROTO_OA_GET_TRENDBARS_REQ({
            ctidTraderAccountId: this.config.tradingAccount.id,
            symbolId: symbol.symbolId,
            period: this.config.trading.period,
            fromTimestamp: Date.now() - (this.config.trading.historyHours * 60 * 60 * 1000),
            toTimestamp: Date.now()
        }));
    }

    handleSpotEvent(payload) {
        if (payload) {
            console.log(`${this.socketClient.id}************************${JSON.stringify(payload, null, 2)}`);
            const spotData = {
                symbolId: payload.symbolId,
                bid: payload.bidPrice || payload.bid,
                ask: payload.askPrice || payload.ask,
                // timestamp: payload.timestamp
            };

            // إرسال البيانات للعميل المحدد
            this.socketClient.emit('spotUpdate', spotData);
        }
    }

    handleTrendBars(payload) {
        if (payload.trendbar && this.socketClient) {
            // console.log(JSON.stringify(payload, null, 2));
            // إرسال بيانات الترند للعميل المحدد
            this.socketClient.emit('trendBars', payload);
        }
    }

    handleSymbolsList(client, payload) {
        const symbolToTrade = payload.symbol.find(s => s.symbolName === this.config.trading.symbol);
        if (symbolToTrade) {
            this.symbolData = symbolToTrade;
            this.subscribeToSymbol(client, symbolToTrade);

            // إرسال معلومات الرمز للعميل
            if (this.socketClient) {
                this.socketClient.emit('symbolInfo', {
                    symbolId: symbolToTrade.symbolId,
                    symbolName: symbolToTrade.symbolName
                });
            }
        } else {
            console.error(`Symbol ${this.config.trading.symbol} not found`);
            if (this.socketClient) {
                this.socketClient.emit('error', {
                    message: `Symbol ${this.config.trading.symbol} not found`
                });
            }
        }
    }

    closeMultipleTrades(client, trades) {
        if (!Array.isArray(trades)) {
            console.error('Trades must be an array');
            return;
        }

        this.pendingClosePositions = new Set();
        this.closedPositions = [];

        trades.forEach(trade => {
            this.pendingClosePositions.add(trade.positionId);
            this.closeTrade(client, {
                positionId: trade.positionId,
                volume: trade.volume,
                ctidTraderAccountId: trade.ctidTraderAccountId,
                symbolId: trade.symbolId
            });
        });
    }

    handleClosePositionRes(payload) {
        if (!payload.deal) return;
        if (!this.pendingClosePositions) return;
        this.closedPositions.push({
            status: 'success',
            positionId: payload.position.positionId,
            ...payload,
            deal: payload.deal
        });
        // إزالة الصفقة من القائمة
        this.pendingClosePositions.delete(payload.position.positionId);

        // إذا تم إغلاق جميع الصفقات، نرسل النتيجة النهائية
        if (this.pendingClosePositions.size === 0) {
            if (this.socketClient) {
                this.socketClient.emit('closeTradeResponse', {
                    status: 'completed',
                    closedPositions: this.closedPositions
                });
            }
            // تنظيف البيانات
            this.pendingClosePositions = null;
            this.closedPositions = null;
        }
    }

    closeTrade(client, tradeData) {
        client.write(FACTORY.PROTO_OA_CLOSE_POSITION_REQ({
            ctidTraderAccountId: this.config.tradingAccount.id,
            positionId: tradeData.positionId,
            volume: tradeData.volume
        }));
    }

    cancelMultipleOrders(client, orders) {
        if (!Array.isArray(orders)) {
            console.error('Orders must be an array');
            return;
        }

        this.pendingCancelOrders = new Set();
        this.canceledOrders = [];

        orders.forEach(order => {
            this.pendingCancelOrders.add(order.orderId);
            this.cancelOrder(client, {
                orderId: order.orderId,
                ctidTraderAccountId: order.ctidTraderAccountId || this.config.tradingAccount.id
            });
        });
    }

    cancelOrder(client, orderData) {
        client.write(FACTORY.PROTO_OA_CANCEL_ORDER_REQ({
            ctidTraderAccountId: orderData.ctidTraderAccountId,
            orderId: orderData.orderId
        }));
    }

    handleCancelOrderRes(payload) {
        if (!this.pendingCancelOrders) return;
        this.canceledOrders.push({
            status: 'success',
            orderId: payload.order.orderId,
            ...payload

        });
        this.pendingCancelOrders.delete(payload.order.orderId);
        if (this.pendingCancelOrders.size === 0) {
            if (this.socketClient) {
                this.socketClient.emit('cancelOrdersResponse', {
                    status: 'completed',
                    canceledOrders: this.canceledOrders
                });
            }
            this.pendingCancelOrders = null;
            this.canceledOrders = null;
        }
    }

    isPositionExecution(payload) {
        // console.log(`---------------payload.executionType--${payload.executionType}`);
        // console.log(`---------------payload.order?.orderType--${payload.order?.orderType}`);
        // console.log(`---------------payload.position?.positionStatus--${payload.position?.positionStatus}`);
        // console.log("----------------------------------------------------------");
        return (payload.executionType === 2 || payload.executionType === 3) &&
            payload.order?.orderType === 1 &&
            (payload.position?.positionStatus === 1 || payload.position?.positionStatus === 2);
    }

    isOrderExecution(payload) {
        return payload.executionType === 5 &&
            payload.order?.orderType === 2;
    }

    handleExecutionEvent(payload) {

        if (this.isPositionExecution(payload)) {
            console.log('Position execution with deal:', {
                positionId: payload.position.positionId,
                price: payload.position.price,
                status: payload.position.positionStatus
            });
            this.handleClosePositionRes(payload);
            // معالجة البوزيشن
        } else if (this.isOrderExecution(payload)) {
            console.log('Order execution:', {
                orderId: payload.order.orderId,
                limitPrice: payload.order.limitPrice,
                status: payload.order.orderStatus
            });
            this.handleCancelOrderRes(payload);
            // معالجة الأوردر
        }
    }
}

module.exports = SpotwareHandler;