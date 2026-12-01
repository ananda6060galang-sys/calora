import React, { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { authService } from '../services/authService';
import { useAdmin } from '../context/AdminContext';
import { useThemeLanguage } from '../context/ThemeLanguageContext';
import {
  AlertCircle,
} from 'lucide-react';
import bannerLogin from '../assets/banner_login.png';

export const Login: React.FC = () => {
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [error, setError] = useState<string | null>(null);
  const [isLoading, setIsLoading] = useState(false);

  const { setUser, refreshAll } = useAdmin();
  const { language, setLanguage } = useThemeLanguage();
  const navigate = useNavigate();

  const handleLogin = async (e: React.FormEvent) => {
    e.preventDefault();
    setIsLoading(true);
    setError(null);

    const result = await authService.login(email.trim(), password.trim());

    if (result.error) {
      setIsLoading(false);
      if (result.error === 'ACCESS_DENIED') {
        setError(
          language === 'id'
            ? 'Akses Ditolak: Akun ini tidak memiliki hak administrator.'
            : 'Access Denied: This account does not possess administrative privileges.'
        );
      } else {
        setError(result.error);
      }
      return;
    }

    setUser(result.user);
    await refreshAll();
    setIsLoading(false);
    navigate('/dashboard');
  };

  return (
    <div className="min-h-screen w-screen bg-[#E9EFE8] dark:bg-[#0B140E] flex items-center justify-center p-4 sm:p-8 select-none font-sans transition-colors">
      {/* Main Card */}
      <div className="w-full max-w-[1000px] bg-white dark:bg-[#141C17] border border-[#E3EAE5] dark:border-[#243025] rounded-[28px] shadow-soft flex flex-col lg:flex-row p-2.5">
        {/* Left Image Section */}
        <div className="relative w-full lg:w-[45%] h-[280px] lg:h-[600px] rounded-[22px] overflow-hidden bg-[#0B1B10] flex-shrink-0">
          <img
            src={bannerLogin}
            alt="Calora Banner"
            className="w-full h-full object-cover"
          />
        </div>

        {/* Right Form Section */}
        <div className="w-full lg:w-[55%] flex flex-col justify-between p-6 sm:p-8 lg:p-12">
          {/* Top-right Bilingual Switch */}
          <div className="flex justify-end">
            <div
              role="group"
              aria-label="Language switcher"
              className="h-9 rounded-full bg-[#F4F7F4] dark:bg-[#1C2820] border border-[#E3EAE5] dark:border-[#2D382D] p-1 inline-flex items-center gap-0.5"
            >
              <button
                type="button"
                onClick={() => setLanguage('en')}
                className={`px-3.5 h-full rounded-full text-xs font-bold transition-all cursor-pointer ${
                  language === 'en'
                    ? 'bg-[#B8FF3B] text-[#0C2417] shadow-2xs'
                    : 'text-[#5E6D61] dark:text-[#98A89A] hover:text-[#0B1B10] dark:hover:text-white'
                }`}
              >
                EN
              </button>
              <button
                type="button"
                onClick={() => setLanguage('id')}
                className={`px-3.5 h-full rounded-full text-xs font-bold transition-all cursor-pointer ${
                  language === 'id'
                    ? 'bg-[#B8FF3B] text-[#0C2417] shadow-2xs'
                    : 'text-[#5E6D61] dark:text-[#98A89A] hover:text-[#0B1B10] dark:hover:text-white'
                }`}
              >
                ID
              </button>
            </div>
          </div>

          <div className="w-full max-w-sm mx-auto space-y-8 my-auto py-6">
            <div className="space-y-2">
              <h1 className="text-3xl font-black text-[#0B1B10] dark:text-[#FAFAFA] tracking-tight">
                {language === 'id' ? 'Masuk' : 'Log in'}
              </h1>
              <p className="text-sm text-[#5E6D61] dark:text-[#98A89A] font-medium">
                {language === 'id' ? 'Akses Konsol Admin Calora' : 'Calora Admin Console Access'}
              </p>
            </div>

            {error && (
              <div className="p-3.5 bg-rose-50 dark:bg-rose-950/40 border border-rose-200 dark:border-rose-900 rounded-xl flex items-center space-x-3 text-sm font-semibold text-rose-700 dark:text-rose-300">
                <AlertCircle className="w-4 h-4 shrink-0 text-rose-600 dark:text-rose-400" strokeWidth={2} />
                <span>{error}</span>
              </div>
            )}

            {/* Login Form */}
            <form onSubmit={handleLogin} className="space-y-5">
              <div className="space-y-1.5">
                <label className="text-sm font-semibold text-[#0B1B10] dark:text-zinc-200 block">
                  {language === 'id' ? 'Alamat Email' : 'Email Address'}
                </label>
                <input
                  type="email"
                  required
                  value={email}
                  onChange={(e) => setEmail(e.target.value)}
                  placeholder="admin@calora.app"
                  className="w-full px-4 py-3 rounded-xl border border-[#DCE5DD] dark:border-[#2A342B] bg-[#FAFAF8] dark:bg-[#0F1711] text-sm font-medium text-[#0B1B10] dark:text-white focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[#16A34A] dark:focus-visible:ring-[#B8FF3B] transition-colors placeholder:font-normal placeholder:text-[#8E9B90]"
                />
              </div>

              <div className="space-y-1.5">
                <label className="text-sm font-semibold text-[#0B1B10] dark:text-zinc-200 block">
                  {language === 'id' ? 'Kata Sandi' : 'Password'}
                </label>
                <input
                  type="password"
                  required
                  value={password}
                  onChange={(e) => setPassword(e.target.value)}
                  placeholder="••••••••"
                  className="w-full px-4 py-3 rounded-xl border border-[#DCE5DD] dark:border-[#2A342B] bg-[#FAFAF8] dark:bg-[#0F1711] text-sm font-medium text-[#0B1B10] dark:text-white focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[#16A34A] dark:focus-visible:ring-[#B8FF3B] transition-colors placeholder:font-normal placeholder:text-[#8E9B90]"
                />
              </div>

              <div className="pt-2">
                <button
                  type="submit"
                  disabled={isLoading}
                  className="w-full py-3.5 bg-[#B8FF3B] hover:bg-[#a6eb30] text-[#0C2417] font-bold text-sm rounded-full transition-colors flex items-center justify-center cursor-pointer disabled:opacity-70 disabled:cursor-not-allowed focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[#16A34A] dark:focus-visible:ring-[#B8FF3B]"
                >
                  <span>
                    {isLoading
                      ? language === 'id'
                        ? 'Mengautentikasi...'
                        : 'Authenticating...'
                      : language === 'id'
                      ? 'Masuk'
                      : 'Log in'}
                  </span>
                </button>
              </div>
            </form>

            <div className="text-center pt-2">
              <p className="text-xs text-[#6F7E72] dark:text-[#98A89A] font-medium leading-relaxed">
                {language === 'id'
                  ? 'Dilindungi oleh Supabase Auth & PostgreSQL RLS.'
                  : 'Protected by Supabase Auth & PostgreSQL RLS.'}
              </p>
            </div>
          </div>

          <div className="h-4" />
        </div>
      </div>
    </div>
  );
};
