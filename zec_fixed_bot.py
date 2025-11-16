from hyperliquid.info import Info
import time
import json
from datetime import datetime

print("=== ZEC Fixed Trading Bot ===")
print("Fixed Support/Resistance Logic")
print("Bot is running... Press Ctrl+C to stop")

info = Info()
active_trade = None
price_history = []
last_candle_time = None
trade_cooldown = 0

def calculate_support_resistance(prices):
    if len(prices) < 20:
        return None, None
    recent = prices[-20:]
    resistance = max(recent) + 0.5  # HIGH + buffer = RESISTANCE
    support = min(recent) - 0.5     # LOW - buffer = SUPPORT
    return support, resistance  # FIXED: Correct order

def calculate_stop_loss_take_profit(entry_price, is_long):
    risk = 1.0
    if is_long:
        stop_loss = entry_price - risk
        take_profit = entry_price + (risk * 1.5)
    else:
        stop_loss = entry_price + risk
        take_profit = entry_price - (risk * 1.5)
    return stop_loss, take_profit

while True:
    try:
        market_data = info.all_mids()
        zec_price = float(market_data["ZEC"])
        
        price_history.append(zec_price)
        if len(price_history) > 100:
            price_history.pop(0)
        
        support, resistance = calculate_support_resistance(price_history)
        
        current_time = int(time.time())
        current_minute = current_time // 60
        
        # Update dashboard
        dashboard_data = {
            'timestamp': datetime.now().strftime("%Y-%m-%d %H:%M:%S"),
            'active_trade': active_trade,
            'statistics': {'total_trades': 0, 'total_pnl': 0.0},
            'market_status': {
                'price': zec_price,
                'support': support,
                'resistance': resistance
            }
        }
        with open('dashboard_status.json', 'w') as f:
            json.dump(dashboard_data, f, indent=2)
        
        if support and resistance:
            status = f"Price: ${zec_price:.2f} | Res: ${resistance:.2f} | Sup: ${support:.2f}"
        else:
            status = f"Price: ${zec_price:.2f} | Gathering data..."
        
        if trade_cooldown > 0:
            trade_cooldown -= 1
        
        if last_candle_time != current_minute:
            if last_candle_time is not None and support and resistance:
                print(f"🎯 Candle Closed at ${zec_price:.2f}")
                
                if not active_trade and trade_cooldown == 0:
                    if zec_price > resistance:
                        stop_loss, take_profit = calculate_stop_loss_take_profit(zec_price, True)
                        active_trade = {
                            'type': 'LONG', 
                            'entry': zec_price,
                            'stop_loss': stop_loss,
                            'take_profit': take_profit,
                            'entry_time': datetime.now().strftime("%H:%M:%S")
                        }
                        print(f">>> 🟢 LONG SIGNAL! Entry: ${zec_price:.2f}")
                        print(f"    Above Resistance: ${resistance:.2f}")
                        
                    elif zec_price < support:
                        stop_loss, take_profit = calculate_stop_loss_take_profit(zec_price, False)
                        active_trade = {
                            'type': 'SHORT', 
                            'entry': zec_price,
                            'stop_loss': stop_loss,
                            'take_profit': take_profit,
                            'entry_time': datetime.now().strftime("%H:%M:%S")
                        }
                        print(f">>> 🔴 SHORT SIGNAL! Entry: ${zec_price:.2f}")
                        print(f"    Below Support: ${support:.2f}")
                    else:
                        print("   Price inside range - no trade")
            
            last_candle_time = current_minute
        
        if trade_cooldown > 0:
            status += f" | Cooldown: {trade_cooldown}m"
        
        print(status)
        time.sleep(5)
        
    except Exception as e:
        print(f"Error: {e}")
        time.sleep(10)
