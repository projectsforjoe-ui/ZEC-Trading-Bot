from hyperliquid.info import Info
from hyperliquid.exchange import Exchange
import time
import json
from datetime import datetime

print("=== ZEC Trading Bot with Real-Time Dashboard ===")
print("Run 'python monitor.py' in another terminal to monitor!")
print("Bot is running... Press Ctrl+C to stop")

# Initialize
info = Info()

# Trading state
active_trade = None
price_history = []
last_candle_time = None
trade_cooldown = 0
trade_history = []

# Statistics
total_trades = 0
total_wins = 0
total_losses = 0
total_pnl = 0.0

def calculate_support_resistance(prices):
    if len(prices) < 20:
        return None, None
    recent = prices[-20:]
    resistance = max(recent) + 0.5
    support = min(recent) - 0.5
    return support, resistance

def calculate_stop_loss_take_profit(entry_price, is_long):
    risk = 1.0
    if is_long:
        stop_loss = entry_price - risk
        take_profit = entry_price + (risk * 1.5)
    else:
        stop_loss = entry_price + risk
        take_profit = entry_price - (risk * 1.5)
    return stop_loss, take_profit

def log_trade(trade_type, entry_price, exit_price, pnl, status):
    global total_trades, total_wins, total_losses, total_pnl
    
    trade = {
        'timestamp': datetime.now().strftime("%Y-%m-%d %H:%M:%S"),
        'type': trade_type,
        'entry': entry_price,
        'exit': exit_price,
        'pnl': pnl,
        'status': status
    }
    
    trade_history.append(trade)
    total_trades += 1
    total_pnl += pnl
    
    if pnl > 0:
        total_wins += 1
    else:
        total_losses += 1
    
    # Save to JSON file
    with open('trade_log.json', 'w') as f:
        json.dump({
            'trade_history': trade_history,
            'statistics': get_statistics()
        }, f, indent=2)
    
    return trade

def get_statistics():
    win_rate = (total_wins / total_trades * 100) if total_trades > 0 else 0
    avg_win = (sum(t['pnl'] for t in trade_history if t['pnl'] > 0) / total_wins) if total_wins > 0 else 0
    avg_loss = (sum(t['pnl'] for t in trade_history if t['pnl'] < 0) / total_losses) if total_losses > 0 else 0
    
    return {
        'total_trades': total_trades,
        'total_wins': total_wins,
        'total_losses': total_losses,
        'win_rate': win_rate,
        'total_pnl': total_pnl,
        'average_win': avg_win,
        'average_loss': avg_loss
    }

def update_dashboard():
    """Update real-time status file for monitoring"""
    dashboard_data = {
        'timestamp': datetime.now().strftime("%Y-%m-%d %H:%M:%S"),
        'active_trade': active_trade,
        'statistics': get_statistics(),
        'market_status': {
            'price': float(info.all_mids()["ZEC"]),
            'support': calculate_support_resistance(price_history)[1] if len(price_history) >= 20 else None,
            'resistance': calculate_support_resistance(price_history)[0] if len(price_history) >= 20 else None
        }
    }
    
    with open('dashboard_status.json', 'w') as f:
        json.dump(dashboard_data, f, indent=2)

# Main loop
while True:
    try:
        # Get current ZEC price
        market_data = info.all_mids()
        zec_price = float(market_data["ZEC"])
        
        # Add to price history
        price_history.append(zec_price)
        if len(price_history) > 100:
            price_history.pop(0)
        
        # Calculate dynamic levels
        support, resistance = calculate_support_resistance(price_history)
        
        # Get current minute
        current_time = int(time.time())
        current_minute = current_time // 60
        
        # Update dashboard
        update_dashboard()
        
        # Show status
        if support and resistance:
            status = f"Price: ${zec_price:.2f} | Res: ${resistance:.2f} | Sup: ${support:.2f}"
        else:
            status = f"Price: ${zec_price:.2f} | Gathering data..."
        
        # Decrease cooldown
        if trade_cooldown > 0:
            trade_cooldown -= 1
        
        # Check for new candle
        if last_candle_time != current_minute:
            if last_candle_time is not None and support and resistance:
                print(f"🎯 Candle Closed at ${zec_price:.2f}")
                
                # ENTRY LOGIC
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
                    else:
                        print("   Price inside range - no trade")
            
            last_candle_time = current_minute
        
        # EXIT LOGIC
        if active_trade:
            if active_trade['type'] == 'LONG':
                if zec_price <= active_trade['stop_loss']:
                    pnl = zec_price - active_trade['entry']
                    trade = log_trade('LONG', active_trade['entry'], zec_price, pnl, 'STOP_LOSS')
                    print(f">>> ❌ STOP LOSS HIT! Loss: ${pnl:.2f}")
                    active_trade = None
                    trade_cooldown = 3
                elif zec_price >= active_trade['take_profit']:
                    pnl = zec_price - active_trade['entry']
                    trade = log_trade('LONG', active_trade['entry'], zec_price, pnl, 'TAKE_PROFIT')
                    print(f">>> ✅ TAKE PROFIT HIT! Gain: ${pnl:.2f}")
                    active_trade = None
                    trade_cooldown = 1
            else:  # SHORT trade
                if zec_price >= active_trade['stop_loss']:
                    pnl = active_trade['entry'] - zec_price
                    trade = log_trade('SHORT', active_trade['entry'], zec_price, pnl, 'STOP_LOSS')
                    print(f">>> ❌ STOP LOSS HIT! Loss: ${pnl:.2f}")
                    active_trade = None
                    trade_cooldown = 3
                elif zec_price <= active_trade['take_profit']:
                    pnl = active_trade['entry'] - zec_price
                    trade = log_trade('SHORT', active_trade['entry'], zec_price, pnl, 'TAKE_PROFIT')
                    print(f">>> ✅ TAKE PROFIT HIT! Gain: ${pnl:.2f}")
                    active_trade = None
                    trade_cooldown = 1
        
        # Show cooldown status
        if trade_cooldown > 0:
            status += f" | Cooldown: {trade_cooldown}m"
        
        print(status)
        time.sleep(5)
        
    except Exception as e:
        print(f"Error: {e}")
        time.sleep(10)
