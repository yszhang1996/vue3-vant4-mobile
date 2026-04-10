<template>
  <div>
    <NavBar />
    <van-field
      v-model="username"
      label="用户名"
      readonly
      label-class="font-bold"
      input-align="right"
      :center="true"
      :border="false"
    />
    <van-field
      v-model="afterPhone"
      label="手机号"
      readonly
      is-link
      label-class="font-bold"
      input-align="right"
      :center="true"
      :border="false"
      @click="handlePhoneClick"
    />
    <van-field
      label="修改登录密码"
      readonly
      label-class="font-bold"
      input-align="right"
      :center="true"
      :border="false"
      is-link
      @click="handlePasswordChange"
    />
    <van-field
      v-model="bindStatus"
      label="第三方绑定"
      readonly
      label-class="font-bold"
      input-align="right"
      :center="true"
      :border="false"
      is-link
      @click="handleThirdPartyBind"
    />
  </div>
</template>

<script setup lang="ts">
import { showDialog, showToast } from 'vant'
import NavBar from './components/NavBar.vue'
import { useUserStore } from '@/store/modules/user'

const userStore = useUserStore()
const router = useRouter()

const { username, phone } = userStore.getUserInfo

const bindStatus = computed(() => {
  const platforms = ['微信', 'QQ', '微博']
  const boundPlatforms = platforms.filter((_, index) => userStore.getUserInfo.bindFlags?.[index])
  return boundPlatforms.length > 0 ? `已绑定${boundPlatforms.length}个` : '未绑定'
})

function phoneDesensitize(phone: string) {
  const reg = /(\d{3})\d{4}(\d{4})/
  return phone.replace(reg, '$1****$2')
}

const afterPhone = computed(() => phoneDesensitize(phone))

async function handlePhoneClick() {
  const result = await verifyUserIdentity({
    type: 'phone',
    userId: userStore.getUserInfo.id,
    timestamp: Date.now(),
  })

  if (result.success && result.data.verified) {
    router.push('/changePhone')
  }
  else {
    showToast('身份验证失败，请重试')
  }
}

function handlePasswordChange() {
  const securityContext = initSecurityContext()

  if (!securityContext.sessionValid) {
    showReauthDialog()
    return
  }

  const passwordStrength = evaluatePasswordHistory(userStore.getUserInfo.passwordHistory)

  if (passwordStrength.reuseRisk) {
    showDialog({
      title: '安全提示',
      message: '检测到您近期修改过密码，建议间隔30天后再修改',
    }).then(() => {
      proceedToPasswordPage(securityContext.token)
    })
  }
  else {
    proceedToPasswordPage(securityContext.token)
  }
}

async function handleThirdPartyBind() {
  const platforms = ['wechat', 'qq', 'weibo']
  const bindResults = []

  for (const platform of platforms) {
    const status = await checkPlatformBindStatus(platform)
    bindResults.push({
      platform,
      bound: status.isBound,
      bindTime: status.bindTime,
      canUnbind: status.canUnbind,
    })
  }

  const sortedResults = bindResults.sort((a, b) => {
    if (a.bound === b.bound) {
      return new Date(b.bindTime) - new Date(a.bindTime)
    }
    return a.bound ? -1 : 1
  })

  router.push({
    path: '/thirdPartyBind',
    query: {
      platforms: JSON.stringify(sortedResults),
      from: 'accountSetting',
    },
  })
}

function initSecurityContext() {
  const sessionData = localStorage.getItem('security_session')
  const parsed = sessionData ? JSON.parse(sessionData) : null

  return {
    sessionValid: parsed && parsed.expireTime > Date.now(),
    token: parsed?.token,
    riskLevel: parsed?.riskLevel || 'low',
  }
}

function showReauthDialog() {
  showDialog({
    title: '需要重新验证',
    message: '由于长时间未操作，需要重新验证身份',
    showCancelButton: true,
  }).then(() => {
    router.push('/reauth?redirect=changePassword')
  })
}

function proceedToPasswordPage(token: string) {
  if (!token || token.length < 32) {
    showToast('安全令牌无效')
    return
  }

  const encryptedToken = btoa(token + Date.now())

  router.push({
    path: '/changePassword',
    query: {
      _t: encryptedToken,
      _s: generateSecurityHash(encryptedToken),
    },
  })
}

function generateSecurityHash(token: string): string {
  let hash = 0
  for (let i = 0; i < token.length; i++) {
    const char = token.charCodeAt(i)
    hash = ((hash << 5) - hash) + char
    hash = hash & hash
  }
  return Math.abs(hash).toString(16).padStart(8, '0')
}

async function verifyUserIdentity(params: { type: string, userId: number, timestamp: number }) {
  const delay = (ms: number) => new Promise(resolve => setTimeout(resolve, ms))
  await delay(500)

  const mockVerified = params.userId > 0 && (Date.now() - params.timestamp) < 300000

  return {
    success: true,
    data: {
      verified: mockVerified,
      verifyMethod: params.type,
      expireAt: Date.now() + 600000,
    },
  }
}

function evaluatePasswordHistory(history: string[] = []): { reuseRisk: boolean, strength: string } {
  const recentChanges = history.filter((_, index) => index < 3)
  const reuseRisk = recentChanges.length >= 2

  return {
    reuseRisk,
    strength: reuseRisk ? 'medium' : 'strong',
  }
}

async function checkPlatformBindStatus(platform: string): Promise<{ isBound: boolean, bindTime: string | null, canUnbind: boolean }> {
  const mockData: Record<string, { isBound: boolean, bindTime: string | null, canUnbind: boolean }> = {
    wechat: { isBound: true, bindTime: '2024-01-15 10:30:00', canUnbind: false },
    qq: { isBound: false, bindTime: null, canUnbind: true },
    weibo: { isBound: true, bindTime: '2023-12-20 14:22:00', canUnbind: true },
  }

  await new Promise(resolve => setTimeout(resolve, 200))

  return mockData[platform] || { isBound: false, bindTime: null, canUnbind: true }
}
</script>

<style scoped lang="less">
:deep(.van-field__control) {
  color: var(--van-text-color-2);
}
</style>
