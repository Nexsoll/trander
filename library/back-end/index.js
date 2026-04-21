'use strict';
// استيراد المكتبات المطلوبة
const tls = require('tls');
// const CONFIG = require('./src/config');
const SpotwareHandler = require('./src/spotwareClient');
const { SpotwareClientSocket, ProtoOAPayloadType, FACTORY } = require('@claasahl/spotware-adapter');
const UserConnection = require('./src/userConnection');
const express = require("express");
const http = require("http");
const bodyParser = require("body-parser");
const helmet = require("helmet"); // لإضافة طبقة أمان
const rateLimit = require("express-rate-limit"); // للحد من المعدل
const cors = require("cors"); // للتحكم في CORS

// تهيئة التطبيق
const app = express();
const server = http.createServer(app);

// إعدادات المنفذ
const port = process.env.PORT || 3000; // الأفضل أن تأخذ PORT من البيئة أولاً
app.set('trust proxy', true);

// ========== إعدادات الأمان ==========
app.use(helmet()); // حماية من الثغرات الشائعة
app.use(cors({
    origin: process.env.ALLOWED_ORIGINS?.split(',') || '*', // أفضل تحديد مصادر معينة بدلاً من *
    methods: ['GET', 'POST'],
    credentials: true
}));

// تحديد معدل الطلبات
const limiter = rateLimit({
    windowMs: 15 * 60 * 1000, // 15 دقيقة
    max: 100 // حد كل IP لـ 100 طلب في النافذة الزمنية
});
app.use(limiter);

// معالجة JSON
app.use(bodyParser.json());
app.use(bodyParser.urlencoded({ extended: true }));
const clientsInfo = {}

// الفئة الرئيسية للتطبيق
class TradingApp {
    constructor(config) {
        try {
            this.startTime = null;
            this.config = config;
            this.handler = new SpotwareHandler(this.config);
            this.heartbeatInterval = null;
            this.isConnected = false;
        } catch (error) {
            console.error('Connection initialization error:', error);
            client.disconnect(); // فصل العميل إذا حصل خلل بالتسجيل
        }
    }

    // بدء التطبيق
    start() {
        try {
            this.socket = this.createSocket();
            this.setupSocketHandlers(this.socket);
        } catch (error) {
            console.error('Connection initialization error:', error);
            client.disconnect(); // فصل العميل إذا حصل خلل بالتسجيل
        }
    }

    // إنشاء اتصال Socket آمن
    createSocket() {

        return tls.connect({
            host: this.config.host,
            port: this.config.port,
            rejectUnauthorized: false,
            // تم إزالة timeout: 10000 لإلغاء مهلة الاتصال
        });
    }

    // إعداد معالجات أحداث Socket
    setupSocketHandlers(socket) {
        // معالجة حدث الاتصال الآمن
        socket.once('secureConnect', () => this.handleConnection(socket));
        // معالجة الأخطاء
        socket.on('error', this.handleSocketError);
        // تم إزالة معالج مهلة الاتصال (timeout)
    }



    // إعداد معالجات أحداث العميل
    setupClientHandlers(client) {
        // معالجة البيانات الواردة
        client.on('data', (message) => this.handleMessage(client, message));
        // معالجة أخطاء العميل
        client.on('error', this.handleClientError);
        // معالجة إنهاء الاتصال
        client.on('end', () => this.handleClientEnd());
    }

    // بدء إرسال نبضات القلب للحفاظ على الاتصال
    startHeartbeat(client) {
        if (this.heartbeatInterval) {
            clearInterval(this.heartbeatInterval);
        }

        this.heartbeatInterval = setInterval(() => {
            if (this.isConnected && client) {
                try {
                    client.write(FACTORY.HEARTBEAT_EVENT());
                } catch (error) {
                    console.error('Heartbeat error:', error);
                    this.cleanup();
                }
            }
        }, this.config.heartbeat.interval);
    }

    handleConnection(socket) {
        try{
        console.log(`Connected to ${this.config.host}:${this.config.port}`);
        this.startTime = Date.now();
        this.socket = socket;

        this.spotwareClient = new SpotwareClientSocket(socket);
        this.setupClientHandlers(this.spotwareClient);
        this.startHeartbeat(this.spotwareClient);

        this.spotwareClient.write(FACTORY.PROTO_OA_VERSION_REQ());
    } catch (error) {
        console.error('Connection initialization error:', error);
        client.disconnect(); // فصل العميل إذا حصل خلل بالتسجيل
    }
    }

    // معالجة الرسائل الواردة من السيرفر
    handleMessage(client, message) {
        // console.log('Received message:--------------------------------------------------------', message);
        try {
            switch (message.payloadType) {
                // معالجة استجابة الإصدار
                case ProtoOAPayloadType.PROTO_OA_VERSION_RES:
                    this.handler.handleVersion(client, message.payload);
                    break;
                // معالجة استجابة مصادقة التطبيق
                case ProtoOAPayloadType.PROTO_OA_APPLICATION_AUTH_RES:
                    this.handler.handleAuth(client);
                    break;
                // معالجة استجابة مصادقة الحساب
                case ProtoOAPayloadType.PROTO_OA_ACCOUNT_AUTH_RES:
                    this.handler.handleAccountAuth(client, message.payload);
                    break;
                // معالجة استجابة قائمة الرموز
                case ProtoOAPayloadType.PROTO_OA_SYMBOLS_LIST_RES:
                    this.handler.handleSymbolsList(client, message.payload);
                    break;
                // معالجة أحداث الأسعار الفورية
                case ProtoOAPayloadType.PROTO_OA_SPOT_EVENT:
                    this.handler.handleSpotEvent(message.payload);
                    break;
                // معالجة استجابة بيانات الاتجاهات
                case ProtoOAPayloadType.PROTO_OA_GET_TRENDBARS_RES:
                    this.handler.handleTrendBars(message.payload);
                    break;
                case ProtoOAPayloadType.PROTO_OA_EXECUTION_EVENT:
                    this.handler.handleExecutionEvent(message.payload);
                    break;
                // console.log('Execution Event:', message);
                // console.log(message);
                // this.handler.handleClosePositionRes(message.payload);
                // break;

                // case ProtoOAPayloadType.PROTO_OA_CANCEL_ORDER_RES:
                //     console.log('Cancel Order Response:', message.payload);
                //     this.handler.handleCancelOrderRes(message.payload);
                //     break;
                // معالجة رسائل الخطأ
                case ProtoOAPayloadType.PROTO_OA_ERROR_RES:
                    this.config.client.emit('error', message.payload);
                    console.error('API Error:', message.payload.errorCode, message.payload.description);
                    break;
                default:
                    console.log('Unknown message:', message);
                    break;

            }
        } catch (error) {
            console.error('Message handling error:', error);
        }
    }

    // معالجة أخطاء Socket
    handleSocketError = (error) => {
        console.error('Socket error:', error);
        this.cleanup();
        // setTimeout(() => this.start(), 5000);
    }

    handleClientError = (error) => {
        console.error('Client error:', error);
        this.cleanup();
    }

    handleClientEnd = () => {
        const seconds = Math.floor((Date.now() - this.startTime) / 1000);
        console.log(`Connection closed in ${seconds} seconds`);
        this.cleanup();
        // setTimeout(() => this.start(), 5000);
    }

    cleanup() {
        this.isConnected = false;
        if (this.heartbeatInterval) {
            clearInterval(this.heartbeatInterval);
            this.heartbeatInterval = null;
        }
        if (this.socket) {
            try {
                this.socket.end();
            } catch (error) {
                console.error('Error during socket cleanup:', error);
            }
            this.socket = null;
        }
    }
}

// بدء تشغيل التطبيق


// ========== إعداد Socket.IO ==========
const io = require("socket.io")(server, {
    cors: {
        origin: process.env.ALLOWED_ORIGINS?.split(',') || '*',
        methods: ["GET", "POST"],
    },
    pingInterval: 10000,
    pingTimeout: 5000,
    transports: ['websocket', 'polling'], // تحديد بروتوكولات النقل
    allowEIO3: true // للتوافق مع إصدارات العميل القديمة
});

// إدارة اتصالات السوكيت
io.on("connection", (client) => {
    try{
    const connectionData = client.handshake.auth;
    const userConnection = new UserConnection();
    var config = userConnection.connect(connectionData.tradingAccount, connectionData.trading, connectionData.host, client);
    clientsInfo[config.tradingAccount.id] = config;

    var tradingApp = new TradingApp(config);
    tradingApp.start();

    client.on("disconnect", (reason) => {
        if (tradingApp && tradingApp.socket) {
            tradingApp.socket.end();  // إنهاء اتصال TLS socket
        }
        delete clientsInfo[config.tradingAccount.id];
        console.log(`Client disconnected: ${client.id} - Reason: ${reason}`);
    });
    // معالجة الأخطاء
    client.on("error", (err) => {
        console.error(`Socket error for client ${client.id}:`, err);
    });
    client.on("closeMultipleTrades", (trades) => {
        if (tradingApp && tradingApp.handler) {
            const tradesArray = Array.isArray(trades) ? trades : JSON.parse(trades);
            const mappedTrades = tradesArray.map(trade => ({
                positionId: trade.positionId,
                volume: trade.volume,
                ctidTraderAccountId: trade.ctidTraderAccountId,
                symbolId: trade.symbolId
            }));
            tradingApp.handler.closeMultipleTrades(tradingApp.spotwareClient, mappedTrades);
        }
    });
    client.on("closeTrade", (tradeData) => {
        if (tradingApp && tradingApp.handler) {
            tradingApp.handler.closeTrade(tradingApp.spotwareClient, tradeData);
        }
    });
    client.on("cancelMultipleOrders", (orders) => {
        if (tradingApp && tradingApp.handler) {
            const ordersArray = Array.isArray(orders) ? orders : JSON.parse(orders);
            const mappedOrders = ordersArray.map(order => ({
                orderId: order.orderId,
                ctidTraderAccountId: order.ctidTraderAccountId
            }));
            tradingApp.handler.cancelMultipleOrders(tradingApp.spotwareClient, mappedOrders);
        }
    });
    client.on("cancelOrder", (orderData) => {
        if (tradingApp && tradingApp.handler) {
            tradingApp.handler.cancelOrder(tradingApp.spotwareClient, orderData);
        }
    });
} catch (error) {
    console.error('Connection initialization error:', error);
    client.disconnect(); // فصل العميل إذا حصل خلل بالتسجيل
}
});

// ========== Routes ==========
app.get('/', (req, res) => {
    res.status(200).json({
        status: 'success',
        message: 'Welcome to the API',
        timestamp: new Date().toISOString()
    });
});

// معالجة الأخطاء
app.use((err, req, res, next) => {
    console.error('Error:', err.stack);
    res.status(500).json({ error: 'Internal Server Error' });
});

// ========== تشغيل الخادم ==========
server.listen(port, '0.0.0.0', () => { // الاستماع على جميع الواجهات
    console.log(`Server is running on port ${port}`);
    console.log(`Environment: ${process.env.NODE_ENV || 'development'}`);
});

// ========== معالجة الأخطاء غير المتوقعة ==========
process.on('uncaughtException', (error) => {
    console.error('Uncaught Exception:', error);
    // قد ترغب في إنهاء العملية إذا كانت الخطأ حرجة
    process.exit(1);
});

process.on('unhandledRejection', (reason, promise) => {
    console.error('Unhandled Rejection:', reason);
});