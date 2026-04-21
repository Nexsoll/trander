'use strict';

class UserConnection {
    constructor() {

        this.tradingAccount = null;
        this.tradingConfig = null;
        this.host = null;
        this.client = null;


    }

    connect(accountData, tradingData, host, client) {
        // التحقق من صحة البيانات المدخلة
        if (!this.validateAccountData(accountData) || !this.validateTradingData(tradingData)) {
            throw new Error('Invalid account or trading data');
        }

        this.tradingAccount = accountData;
        this.tradingConfig = tradingData;
        this.host = host;
        this.client = client;
        return {
            client: this.client,
            host: this.host,
            port: 5035,
            tradingAccount: this.validateAccountData(this.tradingAccount) ? this.tradingAccount : null,
            trading: this.validateTradingData(this.tradingConfig) ? this.tradingConfig : null,
            clientId: '6972_5dY3kO6YL5zbriegYF70A4ocjeakFfEPBGwxRBY340wJhTY0r8',
            clientSecret: 'AOZHOvyhVNNpRLaszkhJtBi34Ni5PD8W4LqriFZQbhVU2EvmQU',
            heartbeat: {
                interval: 30000
            }
        };
    }
    

    validateAccountData(accountData) {
        return accountData
            && accountData.id
            && accountData.accessToken
            && typeof accountData.id === 'number'
            && typeof accountData.accessToken === 'string';
    }

    validateTradingData(tradingData) {
        return tradingData
            && tradingData.symbol
            && tradingData.period
            && tradingData.historyHours
            && typeof tradingData.symbol === 'string'
            && typeof tradingData.period === 'number'
            && typeof tradingData.historyHours === 'number';
    }
}

module.exports = UserConnection;